// <copyright file="DungeonEtapasChatCommandPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames;

using System.Collections.Concurrent;
using System.Data.Common;
using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.Pathfinding;
using MUnique.OpenMU.GameLogic.PlugIns.ChatCommands;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Estudo (15/11/2026): entrada da Dungeon das 3 etapas ate o NPC dela existir (o NPC vai chamar o mesmo
/// <see cref="EntrarAsync"/>). Regras do dono: so dentro do Deep Dungeon, nivel 300, 1 vez por dia por personagem
/// (estudo.dungeon_etapas), so o lider da party cria a instancia e os outros da party entram nela em ate 2 minutos.
/// "/dungeon" entra (ou cria, se for o lider), "/dungeon iniciar" (so o lider) comeca antes dos 2 minutos; "/dungeon portal" passa pelo portal perto (o Sim da caixa do portal); "/dungeon matar" (so GM, testes) mata as hordas vivas; "/dungeon ir" (so GM) leva pra horda atual ou pro boss; "/dungeon etapa N" (so GM) pula pra etapa N.
/// GM passa pelo limite do dia (testes).
/// </summary>
[Guid("5B0E3C71-2E0B-4C5E-9E63-0D6A3B1F7E15")]
[PlugIn]
[Display(Name = "Dungeon das 3 etapas", Description = "/dungeon entra ou cria a instancia da party; /dungeon iniciar comeca.")]
[ChatCommandHelp(Command)]
public class DungeonEtapasChatCommandPlugIn : IChatCommandPlugIn
{
    /// <summary>
    /// Nivel minimo.
    /// </summary>
    public const int NivelMinimo = 300;

    /// <summary>
    /// O NPC da entrada (Guardiao da Dungeon, no meio do Deep Dungeon; ferramentas/dungeon_etapas_openmu.py).
    /// </summary>
    public const short NpcGuardiao = 913;

    /// <summary>
    /// Quem falou com o guardiao: onde ele estava e quando (o botao Entrar do dialogo manda /dungeon).
    /// </summary>
    internal static readonly ConcurrentDictionary<Player, (Point Onde, DateTime Quando)> Falou = new();

    private const string Command = "/dungeon";

    private const ushort MapaDeepDungeon = 1;

    private static bool _tabela;

    /// <inheritdoc />
    public string Key => Command;

    /// <inheritdoc />
    public CharacterStatus MinCharacterStatusRequirement => CharacterStatus.Normal;

    /// <summary>
    /// Entra na dungeon da party (ou cria, se for o lider ou estiver sozinho).
    /// </summary>
    /// <param name="player">Quem pediu.</param>
    /// <param name="dificuldade">0 Facil, 1 Normal, 2 Dificil, 3 Infernal, 4 Hardcore (so vale pra quem abre).</param>
    public static async ValueTask EntrarAsync(Player player, int dificuldade = DungeonEtapasContext.Normal)
    {
        if (player.SelectedCharacter is not { } personagem || player.Attributes is null)
        {
            return;
        }

        var gm = personagem.CharacterStatus == CharacterStatus.GameMaster;
        if (player.CurrentMiniGame is not null)
        {
            await player.ShowBlueMessageAsync("Voce ja esta num evento.").ConfigureAwait(false);
            return;
        }

        if (player.CurrentMap?.Definition.Number != MapaDeepDungeon)
        {
            await player.ShowBlueMessageAsync("A Dungeon das 3 etapas abre dentro do Deep Dungeon.").ConfigureAwait(false);
            return;
        }

        if (player.Attributes[Stats.Level] < NivelMinimo)
        {
            await player.ShowBlueMessageAsync($"A Dungeon pede nivel {NivelMinimo}.").ConfigureAwait(false);
            return;
        }

        var def = player.GameContext.Configuration.MiniGameDefinitions.FirstOrDefault(d => d.Type == MiniGameType.DungeonEtapas);
        if (def?.Entrance is null)
        {
            await player.ShowBlueMessageAsync("A Dungeon ainda nao esta configurada no servidor.").ConfigureAwait(false);
            return;
        }

        var lider = player.Party?.PartyMaster;
        var souLider = lider is null || ReferenceEquals(lider, player);
        var rodando = player.GameContext.MiniGames.TryGetRunningMiniGame(def, player);
        if (rodando is null && !souLider)
        {
            await player.ShowBlueMessageAsync($"So o lider da party ({lider!.Name}) pode abrir a Dungeon.").ConfigureAwait(false);
            return;
        }

        if (rodando is { IsJoinable: false })
        {
            await player.ShowBlueMessageAsync("A Dungeon da sua party ja comecou: a entrada fechou.").ConfigureAwait(false);
            return;
        }

        if (!gm && await JaEntrouHojeAsync(personagem.Name).ConfigureAwait(false))
        {
            await player.ShowBlueMessageAsync("Voce ja fez a Dungeon hoje. Volte amanha.").ConfigureAwait(false);
            return;
        }

        var jogo = rodando ?? await player.GameContext.MiniGames.GetOrCreateAsync(def, player).ConfigureAwait(false);
        if (rodando is null && jogo is DungeonEtapasContext novo)
        {
            novo.Teste = gm;
            novo.Dificuldade = Math.Clamp(dificuldade, 0, DungeonEtapasContext.Hardcore);
            player.Logger.LogInformation("DUNGEON {0} aberta por {1} na dificuldade {2}", novo, personagem.Name, DungeonEtapasContext.NomeDificuldade[novo.Dificuldade]);
        }

        var resultado = await jogo.TryEnterAsync(player).ConfigureAwait(false);
        if (resultado != PlayerActions.MiniGames.EnterResult.Success)
        {
            await player.ShowBlueMessageAsync($"Nao deu pra entrar ({resultado}).").ConfigureAwait(false);
            return;
        }

        await MarcarAsync(personagem.Name).ConfigureAwait(false);
        await player.RemoveSummonAsync().ConfigureAwait(false);
        await player.WarpToAsync(def.Entrance).ConfigureAwait(false);
        if (rodando is null && player.Party is { } party)
        {
            foreach (var membro in party.PartyList.OfType<Player>().Where(m => !ReferenceEquals(m, player)))
            {
                await membro.ShowBlueMessageAsync($"{player.Name} abriu a Dungeon das 3 etapas: voce tem 2 minutos pra entrar: fale com o Guardiao da Dungeon no meio do Deep Dungeon.").ConfigureAwait(false);
            }
        }

        if (rodando is null)
        {
            var nomeDif = DungeonEtapasContext.NomeDificuldade[Math.Clamp(dificuldade, 0, DungeonEtapasContext.Hardcore)];
            await player.ShowBlueMessageAsync($"Dungeon aberta ({nomeDif}). A party tem 2 minutos pra entrar; o botao Iniciar do painel comeca antes.").ConfigureAwait(false);
        }
    }

    /// <summary>
    /// O lider comeca antes dos 2 minutos.
    /// </summary>
    /// <param name="player">Quem pediu.</param>
    public static async ValueTask IniciarAsync(Player player)
    {
        if (player.CurrentMiniGame is not DungeonEtapasContext jogo)
        {
            await player.ShowBlueMessageAsync("Voce nao esta na Dungeon.").ConfigureAwait(false);
            return;
        }

        if (player.Party?.PartyMaster is { } lider && !ReferenceEquals(lider, player))
        {
            await player.ShowBlueMessageAsync($"So o lider ({lider.Name}) inicia.").ConfigureAwait(false);
            return;
        }

        if (!jogo.SkipCurrentWait())
        {
            await player.ShowBlueMessageAsync("Nada pra adiantar agora.").ConfigureAwait(false);
        }
    }

    /// <inheritdoc />
    public async ValueTask HandleCommandAsync(Player player, string command)
    {
        var resto = command.Length > Command.Length ? command[Command.Length..].Trim().ToLowerInvariant() : string.Empty;
        if (resto == "matar" && player.SelectedCharacter?.CharacterStatus == CharacterStatus.GameMaster
            && player.CurrentMiniGame is DungeonEtapasContext jogo)
        {
            var n = await jogo.MatarTodosAsync(player).ConfigureAwait(false);
            await player.ShowBlueMessageAsync($"Dungeon: {n} monstros mortos.").ConfigureAwait(false);
        }
        else if (resto is "ir" or "ir boss" && player.SelectedCharacter?.CharacterStatus == CharacterStatus.GameMaster
            && player.CurrentMiniGame is DungeonEtapasContext jogo2)
        {
            var ponto = await jogo2.IrAsync(player, resto == "ir boss").ConfigureAwait(false);
            player.Logger.LogInformation("DUNGEON {0} foi para {1}", player.Name, ponto);
        }
        else if (resto.StartsWith("etapa ", StringComparison.Ordinal) && int.TryParse(resto[6..], out var etapa)
            && player.SelectedCharacter?.CharacterStatus == CharacterStatus.GameMaster
            && player.CurrentMiniGame is DungeonEtapasContext jogo3)
        {
            await jogo3.PularAsync(etapa - 1).ConfigureAwait(false);
        }
        else if (resto == "portal")
        {
            // 24/11: o Sim da caixa "ir para a proxima etapa?" (C1 FA 25); vale ate 8 tiles do portal (andou com a caixa aberta)
            if (player.CurrentMiniGame is not DungeonEtapasContext jogo4 || !await jogo4.UsarPortalAsync(player, 8).ConfigureAwait(false))
            {
                await player.ShowBlueMessageAsync("Chegue mais perto do portal.").ConfigureAwait(false);
            }
        }
        else if (resto == "iniciar")
        {
            await IniciarAsync(player).ConfigureAwait(false);
        }
        else if (player.SelectedCharacter?.CharacterStatus != CharacterStatus.GameMaster && !PertoDoGuardiao(player))
        {
            await player.ShowBlueMessageAsync("Fale com o Guardiao da Dungeon, no meio do Deep Dungeon.").ConfigureAwait(false);
        }
        else
        {
            // 16/11: a janela do portal manda "/dungeon facil|normal|dificil|infernal|hardcore" (o lider escolhe; quem entra
            // pega a da instancia)
            var dif = resto switch { "facil" or "fácil" => 0, "dificil" or "difícil" => 2, "infernal" => 3, "hardcore" => 4, _ => DungeonEtapasContext.Normal };
            await EntrarAsync(player, dif).ConfigureAwait(false);
        }
    }

    /// <summary>
    /// Falou com o guardiao nos ultimos 5 minutos e segue perto dele (ate 8 passos). GM entra de qualquer lugar.
    /// </summary>
    private static bool PertoDoGuardiao(Player player)
    {
        if (!Falou.TryGetValue(player, out var f) || DateTime.UtcNow - f.Quando > TimeSpan.FromMinutes(5))
        {
            return false;
        }

        return player.CurrentMap?.Definition.Number == MapaDeepDungeon && player.Position.EuclideanDistanceTo(f.Onde) <= 8;
    }

    private static async ValueTask<DbConnection> AbrirAsync()
    {
        var c = DbProviderFactories.GetFactory("Npgsql").CreateConnection()!;
        c.ConnectionString = BancoJoias.Conexao ?? throw new InvalidOperationException("BancoJoias.Conexao nao foi definida");
        await c.OpenAsync().ConfigureAwait(false);
        if (!_tabela)
        {
            await using var cmd = c.CreateCommand();
            cmd.CommandText = """
                create schema if not exists estudo;
                create table if not exists estudo.dungeon_etapas (
                    personagem text not null, dia date not null, em timestamptz not null default now(),
                    primary key (personagem, dia));
                """;
            await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
            _tabela = true;
        }

        return c;
    }

    private static async ValueTask<bool> JaEntrouHojeAsync(string nome)
    {
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "select 1 from estudo.dungeon_etapas where personagem = @p and dia = (now() at time zone 'America/Sao_Paulo')::date";
        var p = cmd.CreateParameter();
        p.ParameterName = "p";
        p.Value = nome;
        cmd.Parameters.Add(p);
        return await cmd.ExecuteScalarAsync().ConfigureAwait(false) is not null;
    }

    private static async ValueTask MarcarAsync(string nome)
    {
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "insert into estudo.dungeon_etapas (personagem, dia) values (@p, (now() at time zone 'America/Sao_Paulo')::date) on conflict do nothing";
        var p = cmd.CreateParameter();
        p.ParameterName = "p";
        p.Value = nome;
        cmd.Parameters.Add(p);
        await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
    }
}

/// <summary>
/// Estudo (15/11/2026): o Guardiao da Dungeon (NPC 913) no meio do Deep Dungeon. Falar com ele manda C1 FA 21 e o
/// cliente abre o dialogo com o botao "Entrar na Dungeon", que manda /dungeon (as mesmas regras e recusas do comando).
/// </summary>
[PlugIn]
[Guid("8E3A4C21-7B5D-4F0A-9C16-2D7E5B9A0F43")]
public sealed class DungeonEtapasGuardiaoTalkPlugIn : IPlayerTalkToNpcPlugIn
{
    /// <inheritdoc />
    public async ValueTask PlayerTalksToNpcAsync(Player player, NonPlayerCharacter npc, NpcTalkEventArgs eventArgs)
    {
        if (npc.Definition.Number != DungeonEtapasChatCommandPlugIn.NpcGuardiao)
        {
            return;
        }

        eventArgs.HasBeenHandled = true;
        if (player.CurrentMiniGame is DungeonEtapasContext jogo)
        {
            // 24/11: dentro da dungeon o 913 e o portal pro andar seguinte (nasce onde o ultimo chefe caiu)
            // (24/11: clicar pergunta antes, C1 FA 25; o Sim manda "/dungeon portal")
            if (!await jogo.PerguntarPortalAsync(player, 6).ConfigureAwait(false))
            {
                await player.ShowBlueMessageAsync("Chegue mais perto do portal.").ConfigureAwait(false);
            }

            return;
        }

        DungeonEtapasChatCommandPlugIn.Falou[player] = (npc.Position, DateTime.UtcNow);
        var lider = player.Party?.PartyMaster;
        // C1 FA 21: 1 = lider ou sozinho (abre a instancia), 0 = membro (entra na da party)
        var souLider = lider is null || ReferenceEquals(lider, player);
        if (DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, [0xC1, 5, 0xFA, 0x21, (byte)(souLider ? 1 : 0)]).ConfigureAwait(false);
        }
    }
}
