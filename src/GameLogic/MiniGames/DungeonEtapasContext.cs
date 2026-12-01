// <copyright file="DungeonEtapasContext.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames;

using System.Threading;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.Views;
using MUnique.OpenMU.GameLogic.Views.Inventory;
using MUnique.OpenMU.Interfaces;
using MUnique.OpenMU.Pathfinding;

/// <summary>
/// Estudo (15/11/2026, pedido do Murilo, docs/DUNGEON_3_ETAPAS.md): Dungeon das 3 etapas, instancia por party no
/// Dungeon original (mapa 90), um andar por etapa.
/// 24/11 (dono: "ao inves de um trecho pre-definido na dungeon, eu quero uma fog no mini-mapa, que vai expandindo
/// revelando conforme o player anda pelo mapa, os bosses e sub-bosses sao espalhados aleatoriamente no mapa, e o player
/// precisa achar, somente quando ele mata todos e que ele pode ir pro proximo mapa, abre um portal onde o ultimo boss
/// ou miniboss foi morto"): subchefes e boss nascem em pontos sorteados do andar (longe da chegada e entre si), cada um
/// com uma guarda; os monstros comuns nascem em grupos espalhados pelo andar (ate <see cref="TetoVivos"/> vivos; quando
/// morrem, grupos novos nascem na parte ainda coberta pela nevoa, ate o total da etapa). A nevoa e da party inteira:
/// o servidor guarda as casas de 4x4 tiles reveladas (raio <see cref="RaioNevoa"/> em volta de cada jogador do andar)
/// e manda o mapa de bits no C2 FA 24; o minimapa (C2 FA 22) so mostra o que esta na parte revelada. Quando o ultimo
/// chefe do andar cai, nasce um portal (NPC 913) onde ele morreu; quem pisa nele (ou fala com ele) vai pra chegada do
/// andar seguinte, e a etapa seguinte comeca com o primeiro que passar. No andar 3 o ultimo chefe encerra a dungeon.
/// Boss: golpe por tempo (o da Sephora) que tira 50% da vida em vez de matar. Quem morre volta pra chegada do andar.
/// O mapa da instancia nasce sem os spots normais (MiniGameManager pula o InitializeStateAsync deste tipo).
/// Painel do cliente: C1 FA 20 a cada segundo (estado, segundos, vivos, etapa, chefes mortos, chefes do andar).
/// </summary>
public sealed class DungeonEtapasContext : MiniGameContext
{
    /// <summary>
    /// Maximo de monstros vivos ao mesmo tempo.
    /// </summary>
    public const int TetoVivos = 100;

    /// <summary>
    /// As 3 etapas. Subchefes e bosses sao os monstros 914 a 923 (3D do Meshy, ferramentas/dungeon_bosses; clones no banco do
    /// monstro que era o placeholder, dungeon_etapas_openmu.py), vida trocada aqui; antes da arte
    /// do painel dungeon-bosses ser aprovada.
    /// </summary>
    internal static readonly Etapa[] Etapas =
    {
        new(
            "Etapa 1",
            new short[] { 14, 12, 17, 11 },
            new[] { 20, 30, 40, 50, 60, 70 },
            2,
            50_000,
            new Chefe[] { new(914, "Ciclope Carniceiro", 2_000_000, Kundun(1)), new(915, "Senhor dos Fantasmas", 2_000_000, Weapon(1)) },
            new Chefe(916, "Rainha Larva", 10_000_000, Necklace())),
        new(
            "Etapa 2",
            new short[] { 15, 5, 13, 16 },
            new[] { 20, 30, 40, 50, 60, 70 },
            2,
            100_000,
            new Chefe[] { new(917, "Matriarca Aranha Infernal", 4_000_000, Kundun(2)), new(918, "Cao Infernal Alfa", 4_000_000, Weapon(2)) },
            new Chefe(919, "Lorde Arqueiro de Osso", 20_000_000, Necklace(), Kundun(3), Weapon(3))),
        new(
            "Etapa 3",
            new short[] { 9, 8, 10, 18 },
            new[] { 20, 30, 40, 50, 60, 70 },
            0,
            200_000,
            new Chefe[] { new(920, "Arconte Lich do Trovao", 8_000_000, Weapon(4)), new(921, "Behemoth Touro Venenoso", 8_000_000, Kundun(4)), new(922, "Comandante Cavaleiro Sombrio", 8_000_000, Necklace()) },
            new Chefe(923, "Rainha Gorgona do Abismo", 50_000_000, Kundun(5), Kundun(5), Weapon(5), Weapon(5), Necklace(), Necklace())),
    };

    /// <summary>
    /// Raio (em tiles) que cada jogador revela da nevoa em volta dele.
    /// </summary>
    public const int RaioNevoa = 13;

    /// <summary>
    /// Lado de cada casa da nevoa, em tiles (256 / 4 = 64 casas por lado, 512 bytes no C2 FA 24).
    /// </summary>
    public const int CasaNevoa = 4;

    private const int RaioHorda = 4;
    private const int Grupo = 8;          // monstros por grupo espalhado
    private const int Guarda = 6;         // monstros em volta de cada chefe
    private const int LongeDaChegada = 15;

    private readonly bool[,] _nevoa = new bool[256 / CasaNevoa, 256 / CasaNevoa];
    private readonly List<(Point Onde, int Destino)> _portais = new();
    private int[,] _andar = new int[0, 0];        // andar de cada tile (-1 parede/fora), pela chegada mais perto andando
    private int[,] _distChegada = new int[0, 0];
    private int _nevoaVersao;
    private int _nevoaEnviada = -1;
    private int _chefesTotal;
    private int _chefesMortos;
    private int _faltaNascer;                       // monstros comuns da etapa que ainda nao nasceram
    private string _matadorFinal = string.Empty;

    private readonly IMapInitializer _init;
    private readonly SemaphoreSlim _passo = new(1, 1);
    private readonly HashSet<Monster> _vivos = new();
    private readonly Dictionary<Monster, GolpeDungeon> _bosses = new();
    private readonly HashSet<Monster> _subchefes = new();
    private readonly Point _entrada;

    /// <summary>
    /// 16/11 (dono: "o certo seria nos mapas que deixamos parados, Dungeon, Dungeon 2 e Dungeon 3"): a instancia e o
    /// Dungeon original (mapa 90, ferramentas/dungeon_mapa_original.py); cada etapa comeca na chegada de um andar
    /// (os antigos warps 8, 9 e 10) e o caminho e o mais longo andando a partir dela.
    /// </summary>
    private static readonly Point[] Andares = [new(108, 247), new(232, 126), new(3, 84)];

    private Point Inicio => Andares[Math.Clamp(this._etapa, 0, Andares.Length - 1)];
    private Timer? _relogio;
    private int _etapa = -1;
    private bool _fim;
    private int _rodando;
    private int _meioSegundo;
    private readonly Dictionary<Player, Point> _irPara = new();

    /// <summary>
    /// 24/11 (Murilo: "ao clicar ou entrar no portal, aparecer uma box confirmando se o player quer ir para a proxima
    /// etapa"): quem ja recebeu a pergunta (C1 FA 25) por estar pisando no portal; sai do conjunto quando se afasta.
    /// </summary>
    private readonly HashSet<Player> _noPortal = new();

    /// <summary>
    /// 24/11 (Murilo: "Quando terminar a dungeon, avise o player que se ele nao sair em ate 2 minutos ele sera
    /// transportado pra lorencia"): quando o fim leva quem ficou pra Lorencia (o painel mostra a contagem).
    /// </summary>
    private DateTime _saidaEm = DateTime.MaxValue;

    private static readonly TimeSpan TempoDeSaida = TimeSpan.FromMinutes(2);

    /// <summary>
    /// Initializes a new instance of the <see cref="DungeonEtapasContext"/> class.
    /// </summary>
    /// <param name="key">The key.</param>
    /// <param name="definition">The definition.</param>
    /// <param name="gameContext">The game context.</param>
    /// <param name="mapInitializer">The map initializer.</param>
    public DungeonEtapasContext(MiniGameMapKey key, MiniGameDefinition definition, IGameContext gameContext, IMapInitializer mapInitializer)
        : base(key, definition, gameContext, mapInitializer)
    {
        this._init = mapInitializer;
        var e = definition.Entrance!;
        this._entrada = new Point((byte)((e.X1 + e.X2) / 2), (byte)((e.Y1 + e.Y2) / 2));
        this._relogio = new Timer(_ => this.Tique(), null, TimeSpan.FromSeconds(1), TimeSpan.FromMilliseconds(500));
    }

    /// <summary>
    /// Gets a etapa atual (0 a 2, -1 antes de comecar).
    /// </summary>
    public int EtapaAtual => this._etapa;

    /// <summary>
    /// Gets quantos monstros da dungeon estao vivos.
    /// </summary>
    public int Vivos
    {
        get
        {
            lock (this._vivos)
            {
                return this._vivos.Count;
            }
        }
    }

    /// <summary>
    /// Gets or sets a value indicating whether e teste de GM: hordas com 1/10 dos monstros (o servidor gasta ~1,5 s
    /// por morte com o GM nivel 400, entao a horda cheia nao cabe num teste).
    /// </summary>
    public bool Teste { get; set; }

    /// <summary>
    /// Dificuldade escolhida na janela do portal (16/11, o dono): 0 Facil (sem Box of Necklace), 1 Normal (o de 15/11),
    /// 2 Dificil (1 caixa a mais em cada boss de etapa), 3 Infernal (Dificil + Rage Earring (Right) no boss final),
    /// 4 Hardcore (morreu = sai, o golpe dos bosses mata, o par de Rage Earring no boss final). Multiplica vida, dano e
    /// defesa dos monstros (<see cref="Multiplicador"/>).
    /// </summary>
    public int Dificuldade { get; set; } = Normal;

    /// <summary>
    /// Dificuldade padrao (o "/dungeon" sem nada).
    /// </summary>
    public const int Normal = 1;

    /// <summary>
    /// A ultima: morreu sai, golpe mata.
    /// </summary>
    public const int Hardcore = 4;

    /// <summary>
    /// Vida, dano e defesa dos monstros por dificuldade (Facil, Normal, Dificil, Infernal, Hardcore).
    /// </summary>
    public static readonly float[] Multiplicador = [0.5f, 1f, 2f, 4f, 4f];

    /// <summary>
    /// Nome de cada dificuldade nas mensagens.
    /// </summary>
    public static readonly string[] NomeDificuldade = ["Facil", "Normal", "Dificil", "Infernal", "Hardcore"];

    private float Mult => Multiplicador[Math.Clamp(this.Dificuldade, 0, Multiplicador.Length - 1)];

    /// <inheritdoc />
    protected override TimeSpan CountdownDuration => TimeSpan.FromSeconds(5);

    /// <inheritdoc />
    internal override Point? GetEntrySpawnPosition(Player player)
    {
        lock (this._irPara)
        {
            return this._irPara.Remove(player, out var p) ? p : this.Inicio;
        }
    }

    /// <summary>
    /// O andar de cada tile: BFS andando a partir das chegadas ao mesmo tempo, cada tile fica com a chegada mais perto
    /// (-1 = parede ou sem caminho). Devolve tambem a distancia andando ate a chegada.
    /// </summary>
    internal static (int[,] Andar, int[,] Dist) MedirAndares(bool[,] anda, IReadOnlyList<Point> chegadas)
    {
        var andar = new int[256, 256];
        var dist = new int[256, 256];
        for (var x = 0; x < 256; x++)
        {
            for (var y = 0; y < 256; y++)
            {
                andar[x, y] = -1;
                dist[x, y] = -1;
            }
        }

        var fila = new Queue<Point>();
        for (var i = 0; i < chegadas.Count; i++)
        {
            var c = chegadas[i];
            andar[c.X, c.Y] = i;
            dist[c.X, c.Y] = 0;
            fila.Enqueue(c);
        }

        while (fila.Count > 0)
        {
            var p = fila.Dequeue();
            for (var dx = -1; dx <= 1; dx++)
            {
                for (var dy = -1; dy <= 1; dy++)
                {
                    var nx = p.X + dx;
                    var ny = p.Y + dy;
                    if ((dx | dy) == 0 || nx is < 0 or > 255 || ny is < 0 or > 255 || !anda[nx, ny] || dist[nx, ny] >= 0)
                    {
                        continue;
                    }

                    dist[nx, ny] = dist[p.X, p.Y] + 1;
                    andar[nx, ny] = andar[p.X, p.Y];
                    fila.Enqueue(new Point((byte)nx, (byte)ny));
                }
            }
        }

        return (andar, dist);
    }

    /// <summary>
    /// Sorteia <paramref name="quantos"/> pontos da lista com pelo menos <paramref name="distancia"/> tiles entre eles;
    /// se nao couber, a distancia cai 25% e tenta de novo.
    /// </summary>
    internal static List<Point> Espalhar(IReadOnlyList<Point> candidatos, int quantos, double distancia)
    {
        var escolhidos = new List<Point>();
        if (candidatos.Count == 0)
        {
            return escolhidos;
        }

        while (escolhidos.Count < quantos)
        {
            var achou = false;
            for (var tenta = 0; tenta < 300 && !achou; tenta++)
            {
                var p = candidatos[Random.Shared.Next(candidatos.Count)];
                if (escolhidos.All(e => e.EuclideanDistanceTo(p) >= distancia))
                {
                    escolhidos.Add(p);
                    achou = true;
                }
            }

            if (!achou)
            {
                distancia *= 0.75;
                if (distancia < 1)
                {
                    escolhidos.Add(candidatos[Random.Shared.Next(candidatos.Count)]);
                }
            }
        }

        return escolhidos;
    }

    /// <summary>
    /// Gets quantos chefes (subchefes e boss) o andar atual tem e quantos ja cairam.
    /// </summary>
    internal (int Mortos, int Total) Chefes => (this._chefesMortos, this._chefesTotal);

    /// <summary>
    /// Gets a casa da nevoa (x, y em casas de <see cref="CasaNevoa"/> tiles) ja foi revelada.
    /// </summary>
    internal bool Revelado(int x, int y)
    {
        lock (this._nevoa)
        {
            return this._nevoa[x / CasaNevoa, y / CasaNevoa];
        }
    }

    /// <inheritdoc />
    protected override async ValueTask OnGameStartAsync(ICollection<Player> players)
    {
        await base.OnGameStartAsync(players).ConfigureAwait(false);
        (this._andar, this._distChegada) = MedirAndares(this.Map.Terrain.WalkMap, Andares);
        var tamanhos = Enumerable.Range(0, Andares.Length).Select(i => this.TilesDoAndar(i, 0).Count);
        this.Logger.LogInformation("DUNGEON {0}: comecou com {1} jogadores, andares de {2} tiles", this, players.Count, string.Join("/", tamanhos));
        await this.ComecarEtapaAsync(0, false).ConfigureAwait(false);
    }

    /// <inheritdoc />
    protected override void OnMonsterDied(object? sender, DeathInformation e)
    {
        base.OnMonsterDied(sender, e);
        if (sender is not Monster m)
        {
            return;
        }

        bool eraBoss, eraSub;
        lock (this._vivos)
        {
            if (!this._vivos.Remove(m))
            {
                return;
            }

            eraBoss = this._bosses.Remove(m);
            eraSub = this._subchefes.Remove(m);
        }

        var onde = m.Position;
        if ((eraBoss || eraSub) && DisputaDano.EnviarCru is { } enviarFim)
        {
            // fecha a barra do boss no cliente (C1 FA 02, resultado 0 = morreu)
            var fim = DisputaDano.Fim((ushort)m.Id, 0, e.KillerName);
            _ = Task.Run(async () =>
            {
                foreach (var p in await this.JogadoresAsync().ConfigureAwait(false))
                {
                    await enviarFim(p, fim).ConfigureAwait(false);
                }
            });
        }

        _ = Task.Run(async () =>
        {
            try
            {
                if (eraBoss || eraSub)
                {
                    await this.ChefeMorreuAsync(m, onde, e.KillerName, eraBoss).ConfigureAwait(false);
                }
                else
                {
                    await this.RepovoarAsync().ConfigureAwait(false);
                }
            }
            catch (Exception ex)
            {
                this.Logger.LogError(ex, "DUNGEON {0}: erro ao avancar", this);
            }
        });
    }

    /// <inheritdoc />
    protected override async ValueTask GameEndedAsync(ICollection<Player> finishers)
    {
        if (!this._fim)
        {
            await this.AvisoAsync("Tempo esgotado: a Dungeon terminou.").ConfigureAwait(false);
        }

        await base.GameEndedAsync(finishers).ConfigureAwait(false);

        // quem nao sair em 2 minutos vai pra Lorencia (a saida do minigame, 3 min depois, ja nao acha ninguem)
        this._saidaEm = DateTime.UtcNow + TempoDeSaida;
        await this.AvisoAsync("Se voce nao sair em ate 2 minutos, sera levado para Lorencia.").ConfigureAwait(false);
        _ = Task.Run(async () =>
        {
            try
            {
                await Task.Delay(TempoDeSaida - TimeSpan.FromSeconds(30)).ConfigureAwait(false);
                await this.AvisoAsync("30 segundos: depois disso voce sera levado para Lorencia.").ConfigureAwait(false);
                await Task.Delay(TimeSpan.FromSeconds(30)).ConfigureAwait(false);
                await this.LevarParaLorenciaAsync().ConfigureAwait(false);
            }
            catch (Exception ex)
            {
                this.Logger.LogError(ex, "DUNGEON {0}: erro ao levar pra Lorencia", this);
            }
        });
    }

    /// <summary>
    /// 2 minutos depois do fim: quem ainda esta no mapa da dungeon vai pra um portao de chegada de Lorencia (mapa 0).
    /// </summary>
    private async ValueTask LevarParaLorenciaAsync()
    {
        var portoes = this.GameContext.Configuration.Maps.FirstOrDefault(m => m.Number == 0)?.ExitGates.Where(g => g.IsSpawnGate).ToList();
        foreach (var p in await this.JogadoresAsync().ConfigureAwait(false))
        {
            if (p.CurrentMap != this.Map)
            {
                continue;
            }

            this.Logger.LogInformation("DUNGEON {0}: {1} levado pra Lorencia", this, p.Name);
            if (portoes is { Count: > 0 })
            {
                await p.WarpToAsync(portoes[Random.Shared.Next(portoes.Count)]).ConfigureAwait(false);
            }
            else
            {
                await p.WarpToSafezoneAsync().ConfigureAwait(false);
            }
        }
    }

    /// <inheritdoc />
    protected override async ValueTask DisposeAsyncCore()
    {
        if (this._relogio is { } relogio)
        {
            this._relogio = null;
            await relogio.DisposeAsync().ConfigureAwait(false);
        }
        await base.DisposeAsyncCore().ConfigureAwait(false);
    }

    private static Caixa Kundun(int mais) => new(11, (byte)(7 + mais));

    private static Caixa Weapon(int mais) => new(154, (byte)(7 + mais));

    private static Caixa Necklace() => new(155, 0);

    /// <summary>
    /// Comeca o andar <paramref name="etapa"/>: zera a nevoa, sorteia os chefes (cada um com a guarda) e espalha os
    /// grupos de monstros comuns. Sem efeito se a etapa ja comecou (dois jogadores pisando no portal juntos).
    /// </summary>
    private async ValueTask ComecarEtapaAsync(int etapa, bool levarTodos)
    {
        var et = Etapas[etapa];
        await this._passo.WaitAsync().ConfigureAwait(false);
        try
        {
            if (etapa <= this._etapa && !levarTodos)
            {
                return;
            }

            this._etapa = etapa;
            this._chefesMortos = 0;
            lock (this._nevoa)
            {
                Array.Clear(this._nevoa);
                this._nevoaVersao++;
            }

            if (levarTodos && etapa > 0)
            {
                foreach (var p in await this.JogadoresAsync().ConfigureAwait(false))
                {
                    await this.TeleportarAsync(p, this.Inicio).ConfigureAwait(false);
                }
            }

            var tiles = this.TilesDoAndar(etapa, LongeDaChegada);
            if (tiles.Count == 0)
            {
                tiles = this.TilesDoAndar(etapa, 0);
            }

            // chefes: no terco mais longe da chegada (andando) e longe entre si
            var maior = tiles.Count == 0 ? 0 : tiles.Max(t => this._distChegada[t.X, t.Y]);
            var longe = tiles.Where(t => this._distChegada[t.X, t.Y] >= maior * 0.35).ToList();
            var chefes = et.Subchefes.Select(c => (Chefe: c, Boss: false)).Append((Chefe: et.Boss, Boss: true)).ToList();
            var pontos = Espalhar(longe.Count > 0 ? longe : tiles, chefes.Count, 40);
            this._chefesTotal = Math.Min(chefes.Count, pontos.Count);
            var guarda = this.Teste ? 1 : Guarda;
            for (var i = 0; i < this._chefesTotal; i++)
            {
                var (chefe, boss) = chefes[i];
                await this.NascerAsync(chefe.Monstro, pontos[i], chefe.Vida, chefe, boss).ConfigureAwait(false);
                for (var g = 0; g < guarda; g++)
                {
                    await this.NascerAsync(et.Monstros[Random.Shared.Next(et.Monstros.Length)], pontos[i], et.VidaHorda, null, false).ConfigureAwait(false);
                }

                this.Logger.LogInformation("DUNGEON {0}: {1} em {2}", this, chefe.Nome, pontos[i]);
            }

            var total = et.Hordas.Sum();
            this._faltaNascer = Math.Max(0, (this.Teste ? Math.Max(1, total / 10) : total) - (guarda * this._chefesTotal));

            // primeira leva: grupos espalhados pelo andar inteiro, ate o teto de vivos
            var grupos = Math.Max(0, Math.Min(this._faltaNascer, TetoVivos - this.Vivos)) / Grupo;
            foreach (var centro in Espalhar(tiles, grupos, 14))
            {
                await this.NascerGrupoAsync(centro).ConfigureAwait(false);
            }
        }
        finally
        {
            this._passo.Release();
        }

        await this.RepovoarAsync().ConfigureAwait(false);
        await this.AvisoAsync($"{et.Nome} de 3: explore o andar e encontre os {this._chefesTotal} chefes. O mapa (Tab) revela por onde a party passa.").ConfigureAwait(false);
    }

    /// <summary>
    /// Os tiles andaveis do andar com pelo menos <paramref name="longe"/> passos da chegada.
    /// </summary>
    private List<Point> TilesDoAndar(int andar, int longe)
    {
        var lista = new List<Point>();
        if (this._andar.Length == 0)
        {
            return lista;
        }

        for (var x = 0; x < 256; x++)
        {
            for (var y = 0; y < 256; y++)
            {
                if (this._andar[x, y] == andar && this._distChegada[x, y] >= longe)
                {
                    lista.Add(new Point((byte)x, (byte)y));
                }
            }
        }

        return lista;
    }

    private async ValueTask NascerGrupoAsync(Point centro)
    {
        var et = Etapas[this._etapa];
        var n = Math.Min(Grupo, this._faltaNascer);
        this._faltaNascer -= n;
        for (var i = 0; i < n; i++)
        {
            await this.NascerAsync(et.Monstros[Random.Shared.Next(et.Monstros.Length)], centro, et.VidaHorda, null, false).ConfigureAwait(false);
        }
    }

    /// <summary>
    /// Monstros comuns que morreram dao lugar a grupos novos, enquanto a etapa tiver monstros por nascer: na parte do
    /// andar ainda coberta pela nevoa e longe dos jogadores (ninguem ve nascer).
    /// </summary>
    private async ValueTask RepovoarAsync()
    {
        if (this._etapa < 0 || !this.IsEventRunning || this._faltaNascer <= 0)
        {
            return;
        }

        await this._passo.WaitAsync().ConfigureAwait(false);
        try
        {
            if (this._faltaNascer <= 0 || this.Vivos + Math.Min(Grupo, this._faltaNascer) > TetoVivos)
            {
                return;
            }

            var jogadores = (await this.JogadoresAsync().ConfigureAwait(false)).Select(p => p.Position).ToList();
            var tiles = this.TilesDoAndar(this._etapa, LongeDaChegada);
            var escondidos = tiles.Where(t => !this.Revelado(t.X, t.Y) && jogadores.All(j => j.EuclideanDistanceTo(t) > RaioNevoa + 6)).ToList();
            var onde = escondidos.Count > 0 ? escondidos : tiles.Where(t => jogadores.All(j => j.EuclideanDistanceTo(t) > RaioNevoa + 6)).ToList();
            while (this._faltaNascer > 0 && onde.Count > 0 && this.Vivos + Math.Min(Grupo, this._faltaNascer) <= TetoVivos)
            {
                await this.NascerGrupoAsync(onde[Random.Shared.Next(onde.Count)]).ConfigureAwait(false);
            }
        }
        finally
        {
            this._passo.Release();
        }
    }

    /// <summary>
    /// Um chefe caiu. O ultimo do andar abre o portal onde caiu (andares 1 e 2) ou encerra a dungeon (andar 3).
    /// </summary>
    private async ValueTask ChefeMorreuAsync(Monster m, Point onde, string matador, bool boss)
    {
        var etapa = this._etapa;
        var et = Etapas[etapa];
        var nome = et.Subchefes.Append(et.Boss).FirstOrDefault(c => c.Monstro == m.Definition.Number)?.Nome ?? m.Definition.Designation;
        if (boss && etapa == Etapas.Length - 1)
        {
            this._matadorFinal = matador;
        }

        var mortos = Interlocked.Increment(ref this._chefesMortos);
        this.Logger.LogInformation("DUNGEON {0}: {1} morto por {2} em {3} ({4} de {5} chefes da etapa {6})", this, nome, matador, onde, mortos, this._chefesTotal, etapa + 1);
        if (mortos < this._chefesTotal)
        {
            var faltam = this._chefesTotal - mortos;
            await this.AvisoAsync($"{nome} caiu! {(faltam == 1 ? "Falta 1 chefe" : $"Faltam {faltam} chefes")} neste andar.").ConfigureAwait(false);
            await this.RepovoarAsync().ConfigureAwait(false);
            return;
        }

        if (mortos > this._chefesTotal)
        {
            return;
        }

        if (etapa + 1 < Etapas.Length)
        {
            // 24/11 (Murilo: "faca ele aparecer uns 2 segundos depois"): o portal nasce 2 s depois do ultimo chefe cair
            await Task.Delay(TimeSpan.FromSeconds(2)).ConfigureAwait(false);
            if (this.State != MiniGameState.Playing || this._etapa != etapa)
            {
                return;
            }

            var portal = await this.AbrirPortalAsync(onde, etapa + 1).ConfigureAwait(false);
            await this.AvisoAsync($"{nome} era o ultimo chefe! Um portal abriu onde ele caiu ({portal.X}, {portal.Y}): entre nele (ou clique) para ir a {Etapas[etapa + 1].Nome}.").ConfigureAwait(false);
            return;
        }

        await this.FimAsync(string.IsNullOrEmpty(this._matadorFinal) ? matador : this._matadorFinal).ConfigureAwait(false);
    }

    /// <summary>
    /// O portal (NPC 913, o mesmo anel de pedra do Guardiao) num tile andavel perto de <paramref name="onde"/>.
    /// </summary>
    private async ValueTask<Point> AbrirPortalAsync(Point onde, int destino)
    {
        var anda = this.Map.Terrain.WalkMap;
        var ponto = onde;
        if (!anda[onde.X, onde.Y])
        {
            ponto = this.TilesDoAndar(destino - 1, 0).OrderBy(t => t.EuclideanDistanceTo(onde)).FirstOrDefault(onde);
        }

        lock (this._portais)
        {
            this._portais.Add((ponto, destino));
        }

        if (this.GameContext.Configuration.Monsters.FirstOrDefault(d => d.Number == DungeonEtapasChatCommandPlugIn.NpcGuardiao) is { } def)
        {
            var area = new MonsterSpawnArea
            {
                GameMap = this.Map.Definition,
                MonsterDefinition = def,
                X1 = ponto.X,
                X2 = ponto.X,
                Y1 = ponto.Y,
                Y2 = ponto.Y,
                Direction = Direction.South,
                Quantity = 1,
                SpawnTrigger = SpawnTrigger.OnceAtWaveStart,
                WaveNumber = 201,
            };
            await this._init.InitializeSpawnAsync(0, this.Map, area, this).ConfigureAwait(false);
        }

        this.Logger.LogInformation("DUNGEON {0}: portal pra etapa {1} em {2}", this, destino + 1, ponto);
        return ponto;
    }

    /// <summary>
    /// O jogador pisou no portal (ate 2 tiles) ou clicou nele (ate 6): manda C1 FA 25 [etapa de destino, 1 a 3] e o
    /// cliente pergunta se ele quer ir; o Sim manda "/dungeon portal", que chama <see cref="UsarPortalAsync"/>.
    /// </summary>
    /// <param name="player">O jogador.</param>
    /// <param name="perto">Ate quantos tiles do portal vale.</param>
    /// <returns>Se tinha portal perto.</returns>
    internal async ValueTask<bool> PerguntarPortalAsync(Player player, double perto)
    {
        int destino;
        lock (this._portais)
        {
            destino = this._portais.Where(p => p.Onde.EuclideanDistanceTo(player.Position) <= perto).Select(p => p.Destino).DefaultIfEmpty(-1).Max();
        }

        if (destino < 0 || !player.IsAlive || player.CurrentMap != this.Map)
        {
            return false;
        }

        if (DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, [0xC1, 5, 0xFA, 0x25, (byte)(destino + 1)]).ConfigureAwait(false);
        }

        return true;
    }

    /// <summary>
    /// O jogador confirmou o portal ("/dungeon portal"): vai pra chegada do andar seguinte. O primeiro que passa comeca
    /// a etapa.
    /// </summary>
    /// <param name="player">O jogador.</param>
    /// <param name="perto">Ate quantos tiles do portal vale.</param>
    /// <returns>Se passou.</returns>
    internal async ValueTask<bool> UsarPortalAsync(Player player, double perto)
    {
        int destino;
        lock (this._portais)
        {
            var achou = this._portais.Where(p => p.Onde.EuclideanDistanceTo(player.Position) <= perto).Select(p => p.Destino).DefaultIfEmpty(-1).Max();
            destino = achou;
        }

        if (destino < 0 || !player.IsAlive || player.CurrentMap != this.Map)
        {
            return false;
        }

        if (destino > this._etapa)
        {
            await this.ComecarEtapaAsync(destino, false).ConfigureAwait(false);
        }

        this.Logger.LogInformation("DUNGEON {0}: {1} passou pelo portal pra etapa {2}", this, player.Name, destino + 1);
        await this.TeleportarAsync(player, Andares[destino]).ConfigureAwait(false);
        lock (this._noPortal)
        {
            this._noPortal.Remove(player);
        }

        return true;
    }

    private async ValueTask NascerAsync(short numero, Point centro, int vida, Chefe? chefe, bool boss)
    {
        var def = this.GameContext.Configuration.Monsters.FirstOrDefault(m => m.Number == numero);
        if (def is null)
        {
            this.Logger.LogWarning("DUNGEON {0}: monstro {1} nao existe", this, numero);
            return;
        }

        var area = new MonsterSpawnArea
        {
            GameMap = this.Map.Definition,
            MonsterDefinition = def,
            X1 = (byte)Math.Max(centro.X - RaioHorda, 0),
            Y1 = (byte)Math.Max(centro.Y - RaioHorda, 0),
            X2 = (byte)Math.Min(centro.X + RaioHorda, 255),
            Y2 = (byte)Math.Min(centro.Y + RaioHorda, 255),
            Quantity = 1,
            SpawnTrigger = SpawnTrigger.OnceAtWaveStart,
            WaveNumber = 200,
            MaximumHealthOverride = (int)Math.Min(int.MaxValue, vida * (double)this.Mult),
        };
        if (chefe is not null)
        {
            area.X1 = area.X2 = centro.X;
            area.Y1 = area.Y2 = centro.Y;
        }

        var drop = chefe is null ? null : new CaixasDrop(this.GameContext, this.CaixasDe(chefe, boss));
        for (var tenta = 0; tenta < 3; tenta++)
        {
            if (await this._init.InitializeSpawnAsync(0, this.Map, area, this, drop).ConfigureAwait(false) is Monster m)
            {
                // dificuldade: dano e defesa multiplicados no proprio monstro (a definicao e de todos, nao muda)
                if (this.Mult is var mult && Math.Abs(mult - 1) > 0.01f)
                {
                    foreach (var st in new[] { Stats.MinimumPhysBaseDmg, Stats.MaximumPhysBaseDmg, Stats.DefenseBase })
                    {
                        m.Attributes.AddElement(new ConstantElement(mult, AggregateType.Multiplicate), st);
                    }
                }

                lock (this._vivos)
                {
                    this._vivos.Add(m);
                    if (boss)
                    {
                        this._bosses[m] = new GolpeDungeon(m, this.Dificuldade == Hardcore);
                    }
                    else if (chefe is not null)
                    {
                        this._subchefes.Add(m);
                    }
                }

                return;
            }
        }
    }

    /// <summary>
    /// O ultimo chefe do andar 3 caiu: peca do set pra todos, brincos (Infernal e Hardcore) pra quem matou o boss final.
    /// </summary>
    private async ValueTask FimAsync(string matador)
    {
        this._fim = true;
        await this.AvisoAsync("O boss final caiu! Cada um ganhou uma peca do ultimo set da sua classe na mochila.").ConfigureAwait(false);
        var jogadores = await this.JogadoresAsync().ConfigureAwait(false);
        foreach (var p in jogadores)
        {
            await this.DarPecaDoSetAsync(p).ConfigureAwait(false);
        }

        // Infernal: Rage Earring (Right); Hardcore: o par (Left e Right). Direto na mochila de quem matou, Personal.
        var brincos = this.Dificuldade switch { 3 => new short[] { 457 }, Hardcore => new short[] { 449, 457 }, _ => [] };
        if (brincos.Length > 0 && jogadores.FirstOrDefault(p => p.Name == matador) is { } quem)
        {
            var deu = 0;
            foreach (var numero in brincos)
            {
                if (this.GameContext.Configuration.Items.FirstOrDefault(i => i.Group == 12 && i.Number == numero) is { } def
                    && await this.DarItemAsync(quem, new TemporaryItem { Definition = def, Durability = def.Durability }, true, "brinco", numero).ConfigureAwait(false))
                {
                    deu++;
                }
            }

            if (deu > 0)
            {
                await this.AvisoAsync($"{quem.Name} ganhou {(deu > 1 ? "o par de Rage Earring" : "um Rage Earring")} (Personal).").ConfigureAwait(false);
            }
        }
        this.FinishEvent();
    }

    /// <summary>
    /// Uma peca (elmo, armadura, calca, luva ou bota) do set mais alto que a classe veste, excelente como sai da
    /// Box of Kundun +5 (nivel 0, tier 5 guardado no PetExperience), direto na mochila (cheia: cai no chao, so dele).
    /// </summary>
    private async ValueTask DarPecaDoSetAsync(Player player)
    {
        if (GerarPecaDoSet(player) is { } gerado)
        {
            await this.DarItemAsync(player, gerado, true, "set").ConfigureAwait(false);
        }
    }

    private static Item? GerarPecaDoSet(Player player)
    {
        var classe = player.SelectedCharacter?.CharacterClass;
        if (classe is null)
        {
            return null;
        }

        var pecas = player.GameContext.Configuration.Items
            .Where(i => i.Group is >= 7 and <= 11 && i.QualifiedCharacters.Contains(classe))
            .GroupBy(i => i.Group)
            .Select(g => g.OrderByDescending(i => i.DropLevel).First())
            .ToList();
        if (pecas.Count == 0 || player.GameContext.DropGenerator.GenerateItemDrop(new GrupoSet(pecas)) is not { } gerado)
        {
            return null;
        }

        if (gerado.Definition?.PetExperienceFormula is null)
        {
            gerado.PetExperience = (gerado.PetExperience & ~0xF) | 5;
        }

        return gerado;
    }

    /// <summary>
    /// Poe o item na mochila (salvo) e, se <paramref name="personal"/>, marca como Personal (16/11: a peca do set e os
    /// brincos da dungeon). Mochila cheia: Personal nao vai pro chao (fica pra depois, com aviso); o resto cai so dele.
    /// </summary>
    private async ValueTask<bool> DarItemAsync(Player player, Item gerado, bool personal, string tipo = "", int numero = 0)
    {
        if (personal)
        {
            // 16/11 (dono: "Se não tiver espaço no inventário, mande o brinco para o baú"): mochila, senao bau da conta,
            // senao fila de entrega (estudo.entrega_personal), entregue ao logar ou ao abrir o bau quando couber
            var onde = await GuardarPersonalAsync(player, gerado).ConfigureAwait(false);
            if (onde is null)
            {
                await EnfileirarAsync(player.Name, tipo, numero).ConfigureAwait(false);
                await player.ShowBlueMessageAsync($"Mochila e bau cheios: {gerado.Definition?.Name} (Personal) fica guardado e chega quando abrir espaco (ao logar ou abrir o bau).").ConfigureAwait(false);
                this.Logger.LogWarning("DUNGEON {0}: mochila e bau cheios, {1} na fila de entrega: {2}", this, player.Name, gerado.Definition?.Name);
                return true;
            }

            if (onde == "bau")
            {
                await player.ShowBlueMessageAsync($"Mochila cheia: {gerado.Definition?.Name} (Personal) foi pro seu bau.").ConfigureAwait(false);
            }

            this.Logger.LogInformation("DUNGEON {0}: {1} ganhou {2} (Personal) no {3}", this, player.Name, gerado.Definition?.Name, onde);
            return true;
        }

        var item = gerado is TemporaryItem t ? t.MakePersistent(player.PersistenceContext) : gerado;
        if (player.Inventory is { } mochila && await mochila.AddItemAsync(item).ConfigureAwait(false))
        {
            await player.InvokeViewPlugInAsync<IItemAppearPlugIn>(p => p.ItemAppearAsync(item)).ConfigureAwait(false);
            await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        }
        else if (player.CurrentMap is { } mapa)
        {
            await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
            await mapa.AddAsync(new DroppedItem(gerado, player.Position, mapa, player, new[] { player })).ConfigureAwait(false);
        }

        this.Logger.LogInformation("DUNGEON {0}: {1} ganhou {2}", this, player.Name, item.Definition?.Name);
        return true;
    }

    /// <summary>
    /// Item Personal na mochila ou, cheia, no bau da conta. Devolve "mochila", "bau" ou null (nao coube: o item nao fica no banco).
    /// </summary>
    private static async ValueTask<string?> GuardarPersonalAsync(Player player, Item gerado)
    {
        var item = gerado is TemporaryItem t ? t.MakePersistent(player.PersistenceContext) : gerado;
        string? onde = null;
        if (player.Inventory is { } mochila && await mochila.AddItemAsync(item).ConfigureAwait(false))
        {
            onde = "mochila";
            await player.InvokeViewPlugInAsync<IItemAppearPlugIn>(p => p.ItemAppearAsync(item)).ConfigureAwait(false);
        }
        else if (player.Account is { Vault: { } contaBau } conta)
        {
            var bau = player.Vault ?? new Storage(conta.IsVaultExtended ? InventoryConstants.WarehouseSize * 2 : InventoryConstants.WarehouseSize, contaBau);
            if (await bau.AddItemAsync(item).ConfigureAwait(false))
            {
                onde = "bau";
            }
        }

        if (onde is null)
        {
            await player.PersistenceContext.DeleteAsync(item).ConfigureAwait(false);
            return null;
        }

        await player.PersistenceContext.SaveChangesAsync().ConfigureAwait(false);
        await ItemPersonal.MarcarAsync(item).ConfigureAwait(false);
        await ItemPersonal.PacoteAsync(player).ConfigureAwait(false);
        return onde;
    }

    private static async ValueTask EnfileirarAsync(string personagem, string tipo, int numero)
    {
        await using var c = await ItemPersonal.AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "create table if not exists estudo.entrega_personal (id bigserial primary key, personagem text not null, tipo text not null, numero int not null, em timestamptz default now()); insert into estudo.entrega_personal (personagem, tipo, numero) values (@p, @t, @n)";
        foreach (var (k, v) in new (string, object)[] { ("p", personagem), ("t", tipo), ("n", numero) })
        {
            var p = cmd.CreateParameter();
            p.ParameterName = k;
            p.Value = v;
            cmd.Parameters.Add(p);
        }

        await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
    }

    /// <summary>
    /// Entrega o que ficou na fila (mochila e bau cheios) quando o jogador loga ou abre o bau: brinco (tipo "brinco",
    /// numero = item 12/numero) ou peca do set (tipo "set", sorteada de novo pra classe dele).
    /// </summary>
    /// <param name="player">O jogador.</param>
    public static async ValueTask EntregarPendentesAsync(Player player)
    {
        var fila = new List<(long Id, string Tipo, int Numero)>();
        try
        {
            await using var c = await ItemPersonal.AbrirAsync().ConfigureAwait(false);
            await using var cmd = c.CreateCommand();
            cmd.CommandText = "select id, tipo, numero from estudo.entrega_personal where personagem = @p order by id";
            var p = cmd.CreateParameter();
            p.ParameterName = "p";
            p.Value = player.Name;
            cmd.Parameters.Add(p);
            await using var r = await cmd.ExecuteReaderAsync().ConfigureAwait(false);
            while (await r.ReadAsync().ConfigureAwait(false))
            {
                fila.Add((r.GetInt64(0), r.GetString(1), r.GetInt32(2)));
            }
        }
        catch (Exception ex)
        {
            player.Logger.LogWarning("DUNGEON fila de entrega: {0}", ex.Message); // a tabela ainda nao existe: fila vazia
            return;
        }

        if (fila.Count > 0)
        {
            player.Logger.LogInformation("DUNGEON fila de entrega de {0}: {1} itens", player.Name, fila.Count);
        }

        foreach (var (id, tipo, numero) in fila)
        {
            var gerado = tipo == "set" ? GerarPecaDoSet(player)
                : player.GameContext.Configuration.Items.FirstOrDefault(i => i.Group == 12 && i.Number == numero) is { } def
                    ? new TemporaryItem { Definition = def, Durability = def.Durability } : null;
            if (gerado is null || await GuardarPersonalAsync(player, gerado).ConfigureAwait(false) is not { } onde)
            {
                player.Logger.LogInformation("DUNGEON fila de entrega de {0}: {1} {2} ainda nao coube", player.Name, tipo, numero);
                return;
            }

            await using (var c = await ItemPersonal.AbrirAsync().ConfigureAwait(false))
            {
                await using var cmd = c.CreateCommand();
                cmd.CommandText = $"delete from estudo.entrega_personal where id = {id}";
                await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
            }

            player.Logger.LogInformation("DUNGEON entrega da fila pra {0}: {1} no {2}", player.Name, gerado.Definition?.Name, onde);
            await player.ShowBlueMessageAsync($"Entrega da Dungeon: {gerado.Definition?.Name} (Personal) chegou na sua {(onde == "bau" ? "conta, no bau" : "mochila")}.").ConfigureAwait(false);
        }
    }

    /// <summary>
    /// Caixas de um chefe na dificuldade: Facil tira a Box of Necklace; Dificil, Infernal e Hardcore poem 1 Box of
    /// Kundun a mais nos bosses (+2 na etapa 1, +3 na 2, +5 no final).
    /// </summary>
    private Caixa[] CaixasDe(Chefe chefe, bool boss)
    {
        var lista = chefe.Caixas.ToList();
        if (this.Dificuldade == 0)
        {
            lista.RemoveAll(c => c.Numero == 155);
        }
        else if (this.Dificuldade >= 2 && boss)
        {
            lista.Add(Kundun(new[] { 2, 3, 5 }[Math.Clamp(this._etapa, 0, 2)]));
        }

        return lista.ToArray();
    }

    /// <summary>
    /// Testes (GM): mata todos os monstros vivos da dungeon com o credito do GM (drops e avanco normais).
    /// </summary>
    /// <param name="gm">O GM.</param>
    /// <returns>Quantos morreram.</returns>
    internal async ValueTask<int> MatarTodosAsync(Player gm)
    {
        List<Monster> alvos;
        lock (this._vivos)
        {
            alvos = this._vivos.ToList();
        }

        var n = 0;
        foreach (var m in alvos.Where(m => m.IsAlive))
        {
            try
            {
                // so a vida que falta: com uint.MaxValue o ShowHit mandava 65.537 pacotes de 65535 de dano (~1,5 a 8 s por morte)
                await m.ReflectDamageAsync(gm, (uint)Math.Max(1, m.Health)).ConfigureAwait(false);
                n++;
            }
            catch (Exception ex)
            {
                this.Logger.LogWarning(ex, "DUNGEON {0}: matar {1}", this, m);
            }
        }

        this.Logger.LogInformation("DUNGEON {0}: {1} matou {2} de {3} (vivos agora {4})", this, gm.Name, n, alvos.Count, this.Vivos);
        return n;
    }

    /// <summary>
    /// Testes (GM): tira os monstros vivos (sem drop) e pula pra etapa <paramref name="etapa"/> (0 a 2).
    /// </summary>
    /// <param name="etapa">A etapa.</param>
    internal async ValueTask PularAsync(int etapa)
    {
        List<Monster> fora;
        lock (this._vivos)
        {
            fora = this._vivos.ToList();
            this._vivos.Clear();
            this._bosses.Clear();
            this._subchefes.Clear();
        }

        foreach (var m in fora)
        {
            await this.Map.RemoveAsync(m).ConfigureAwait(false);
            m.Dispose();
        }

        await this.ComecarEtapaAsync(Math.Clamp(etapa, 0, Etapas.Length - 1), true).ConfigureAwait(false);
    }

    /// <summary>
    /// Testes (GM): leva o GM pro chefe vivo mais perto (sem chefe: pro portal aberto), dentro da instancia.
    /// </summary>
    /// <param name="gm">O GM.</param>
    /// <returns>O ponto.</returns>
    /// <param name="soBoss">So o boss do andar (teste do golpe).</param>
    internal async ValueTask<Point?> IrAsync(Player gm, bool soBoss = false)
    {
        if (this._etapa < 0)
        {
            return null;
        }

        Point alvo;
        lock (this._vivos)
        {
            var chefe = this._bosses.Keys.Concat(soBoss ? [] : this._subchefes).Where(m => m.IsAlive).OrderBy(m => m.Position.EuclideanDistanceTo(gm.Position)).FirstOrDefault();
            alvo = chefe?.Position ?? this.Inicio;
        }

        lock (this._portais)
        {
            if (this._chefesMortos >= this._chefesTotal && this._portais.LastOrDefault() is { Destino: > 0 } portal && portal.Destino > this._etapa)
            {
                alvo = portal.Onde;
            }
        }

        // 2 tiles do alvo, num tile andavel (no Dungeon original o lado direito do fim do caminho pode ser parede)
        var anda = this.Map.Terrain.WalkMap;
        var perto = alvo;
        foreach (var (dx, dy) in new[] { (2, 0), (-2, 0), (0, 2), (0, -2), (2, 2), (-2, -2), (2, -2), (-2, 2), (1, 0), (-1, 0), (0, 1), (0, -1) })
        {
            var x = alvo.X + dx;
            var y = alvo.Y + dy;
            if (x is >= 0 and < 256 && y is >= 0 and < 256 && anda[x, y])
            {
                perto = new Point((byte)x, (byte)y);
                break;
            }
        }
        if (!this.Map.Terrain.WalkMap[perto.X, perto.Y])
        {
            perto = alvo;
        }

        lock (this._irPara)
        {
            this._irPara[gm] = perto;
        }

        await this.TeleportarAsync(gm, perto).ConfigureAwait(false);
        return perto;
    }

    /// <inheritdoc />
    protected override ValueTask OnObjectRemovedFromMapAsync((GameMap Map, ILocateable Object) args)
    {
        // morreu: o respawn tira do mapa, mas ele volta pro inicio na mesma instancia (regra do dono, 15/11)
        if (args.Object is Player p && !p.IsAlive && this.IsEventRunning && !p.PlayerState.CurrentState.IsDisconnectedOrFinished())
        {
            if (this.Dificuldade == Hardcore)
            {
                // Hardcore: morreu, saiu (o respawn leva pro Deep Dungeon normal)
                this.Logger.LogInformation("DUNGEON {0}: {1} morreu no Hardcore e saiu", this, p.Name);
                _ = p.ShowBlueMessageAsync("Hardcore: voce morreu e saiu da Dungeon.").AsTask();
                return base.OnObjectRemovedFromMapAsync(args);
            }

            p.Died -= this.OnPlayerDied;
            this.Logger.LogInformation("DUNGEON {0}: {1} morreu e volta pro inicio", this, p.Name);
            return ValueTask.CompletedTask;
        }

        return base.OnObjectRemovedFromMapAsync(args);
    }

    /// <summary>
    /// Leva o jogador pra um ponto do mesmo mapa sem tirar ele da instancia (o warp tiraria e encerraria o jogo).
    /// </summary>
    private async ValueTask TeleportarAsync(Player p, Point ponto)
    {
        if (!p.IsAlive || p.CurrentMap != this.Map)
        {
            return;
        }

        lock (this._irPara)
        {
            this._irPara.Remove(p);
        }

        if (this.GameContext.Configuration.Skills.FirstOrDefault(s => s.Number == 6) is { } teleporte)
        {
            await p.TeleportAsync(ponto, teleporte).ConfigureAwait(false);
        }
    }

    private async ValueTask<List<Player>> JogadoresAsync()
    {
        var lista = new List<Player>();
        await this.ForEachPlayerAsync(p =>
        {
            lista.Add(p);
            return Task.CompletedTask;
        }).ConfigureAwait(false);
        return lista;
    }

    private async ValueTask AvisoAsync(string texto)
    {
        this.Logger.LogInformation("DUNGEON {0}: {1}", this, texto);

        // fora da trava dos jogadores: um envio preso nao segura a saida de ninguem
        foreach (var p in await this.JogadoresAsync().ConfigureAwait(false))
        {
            try
            {
                await p.InvokeViewPlugInAsync<IShowMessagePlugIn>(v => v.ShowMessageAsync(texto, MessageType.GoldenCenter)).ConfigureAwait(false);
            }
            catch
            {
                // saiu no meio
            }
        }
    }

    private void Tique()
    {
        if (Interlocked.Exchange(ref this._rodando, 1) == 1)
        {
            return;
        }

        _ = Task.Run(async () =>
        {
            try
            {
                await this.TiqueAsync().ConfigureAwait(false);
            }
            catch (Exception ex)
            {
                this.Logger.LogDebug(ex, "DUNGEON {0}: tique", this);
            }
            finally
            {
                Interlocked.Exchange(ref this._rodando, 0);
            }
        });
    }

    private async ValueTask TiqueAsync()
    {
        if (DisputaDano.EnviarCru is not { } enviar)
        {
            return;
        }

        List<(Monster M, GolpeDungeon G)> bosses;
        lock (this._vivos)
        {
            bosses = this._bosses.Select(kv => (kv.Key, kv.Value)).ToList();
        }

        List<Monster> subs;
        lock (this._vivos)
        {
            subs = this._subchefes.ToList();
        }

        // subchefes: a mesma barra destacada, sem golpe e sem disputa de dano (dono, 16/11)
        foreach (var m in subs)
        {
            if (m.IsAlive && m.CurrentMap is { } mapaSub)
            {
                var barra = DisputaDano.Barra((ushort)m.Id, m.Definition.Number, (int)m.Health, (int)m.Attributes[Stats.MaximumHealth], 0, 0, 0, 0, string.Empty);
                foreach (var p in mapaSub.GetAttackablesInRange(m.Position, DisputaDano.AlcanceBarra).OfType<Player>())
                {
                    _ = enviar(p, barra).AsTask();
                }
            }
        }

        foreach (var (m, g) in bosses)
        {
            if (m.IsAlive && m.CurrentMap is { } mapa)
            {
                var perto = mapa.GetAttackablesInRange(m.Position, DisputaDano.AlcanceBarra).OfType<Player>().ToList();
                if (perto.Count > 0)
                {
                    // barra do boss (a da Sephora, C1 FA 01) pra quem esta perto
                    var barra = DisputaDano.Barra((ushort)m.Id, m.Definition.Number, (int)m.Health, (int)m.Attributes[Stats.MaximumHealth], 0, 0, 0, perto.Count, string.Empty);
                    foreach (var p in perto)
                    {
                        _ = enviar(p, barra).AsTask();
                    }

                    g.Passo(perto, enviar);
                }
                else
                {
                    g.Parar();
                }
            }
        }

        if (++this._meioSegundo % 2 != 0)
        {
            return;
        }

        // painel: C1 FA 20 estado (0 esperando, 1 jogando, 2 fim), segundos (2), vivos (2), etapa, chefes mortos, chefes do
        // andar (24/11; antes horda e hordas), lider, dificuldade
        var estado = this.State switch { MiniGameState.Open or MiniGameState.Closed => 0, MiniGameState.Playing => 1, _ => 2 };
        // segundos: da espera da party (estado 0) ou ate ir pra Lorencia (estado 2, 24/11)
        var segundos = estado switch
        {
            0 => Math.Max(0, (int)(this.EnterEndsAtUtc - DateTime.UtcNow).TotalSeconds),
            2 when this._saidaEm != DateTime.MaxValue => Math.Max(0, (int)Math.Ceiling((this._saidaEm - DateTime.UtcNow).TotalSeconds)),
            _ => 0,
        };
        var et = this._etapa;
        var pacote = new byte[] { 0xC1, 14, 0xFA, 0x20, (byte)estado, 0, 0, 0, 0, (byte)(et + 1), (byte)this._chefesMortos, (byte)this._chefesTotal, 0, (byte)this.Dificuldade };
        BitConverter.TryWriteBytes(pacote.AsSpan(5), (ushort)Math.Clamp(segundos, 0, ushort.MaxValue));
        BitConverter.TryWriteBytes(pacote.AsSpan(7), (ushort)this.Vivos);
        var jogadores = await this.JogadoresAsync().ConfigureAwait(false);
        foreach (var p in jogadores)
        {
            // byte 12: se quem recebe e o lider (ou esta sozinho): o botao Iniciar so aparece pra ele
            var meu = (byte[])pacote.Clone();
            meu[12] = (byte)(p.Party?.PartyMaster is { } lider && !ReferenceEquals(lider, p) ? 0 : 1);
            _ = enviar(p, meu).AsTask();
        }

        if (estado != 1 || et < 0)
        {
            return;
        }

        // quem pisou num portal recebe a pergunta (uma vez; de novo so depois de sair de perto e voltar)
        foreach (var p in jogadores)
        {
            bool pisando;
            lock (this._portais)
            {
                pisando = p.IsAlive && p.CurrentMap == this.Map && this._portais.Any(q => q.Destino > this._etapa && q.Onde.EuclideanDistanceTo(p.Position) <= 2);
            }

            bool novo;
            lock (this._noPortal)
            {
                novo = pisando ? this._noPortal.Add(p) : this._noPortal.Remove(p) && false;
            }

            if (novo)
            {
                await this.PerguntarPortalAsync(p, 2).ConfigureAwait(false);
            }
        }

        // nevoa da party: cada jogador no andar atual revela o raio em volta dele
        this.Revelar(jogadores);
        var versao = this._nevoaVersao;
        if (versao != this._nevoaEnviada || this._meioSegundo % 8 == 0)
        {
            this._nevoaEnviada = versao;
            var nevoa = this.PacoteNevoa();
            foreach (var p in jogadores)
            {
                _ = enviar(p, nevoa).AsTask();
            }
        }

        if (this._meioSegundo % 4 == 0)
        {
            // minimapa: C2 FA 22 quantos, depois x, y, tipo (0 horda, 1 subchefe, 2 boss, 3 portal) do que esta na parte
            // revelada da nevoa
            List<(byte X, byte Y, byte T)> pontos;
            lock (this._vivos)
            {
                pontos = this._vivos.Where(v => v.IsAlive && this.Revelado(v.Position.X, v.Position.Y))
                    .Select(v => (v.Position.X, v.Position.Y, (byte)(this._bosses.ContainsKey(v) ? 2 : this._subchefes.Contains(v) ? 1 : 0)))
                    .Take(TetoVivos + 10).ToList();
            }

            lock (this._portais)
            {
                pontos.AddRange(this._portais.Where(p => p.Destino > this._etapa).Select(p => (p.Onde.X, p.Onde.Y, (byte)3)));
            }

            var mapa = new byte[6 + (pontos.Count * 3)];
            mapa[0] = 0xC2;
            mapa[1] = (byte)(mapa.Length >> 8);
            mapa[2] = (byte)mapa.Length;
            mapa[3] = 0xFA;
            mapa[4] = 0x22;
            mapa[5] = (byte)pontos.Count;
            for (var i = 0; i < pontos.Count; i++)
            {
                mapa[6 + (i * 3)] = pontos[i].X;
                mapa[7 + (i * 3)] = pontos[i].Y;
                mapa[8 + (i * 3)] = pontos[i].T;
            }

            foreach (var p in jogadores)
            {
                _ = enviar(p, mapa).AsTask();
            }
        }
    }

    private void Revelar(IEnumerable<Player> jogadores)
    {
        const int lado = 256 / CasaNevoa;
        var mudou = false;
        lock (this._nevoa)
        {
            foreach (var p in jogadores)
            {
                var x = p.Position.X;
                var y = p.Position.Y;
                if (!p.IsAlive || p.CurrentMap != this.Map || this._andar.Length == 0 || this._andar[x, y] != this._etapa)
                {
                    continue;
                }

                for (var cx = Math.Max(0, (x - RaioNevoa) / CasaNevoa); cx <= Math.Min(lado - 1, (x + RaioNevoa) / CasaNevoa); cx++)
                {
                    for (var cy = Math.Max(0, (y - RaioNevoa) / CasaNevoa); cy <= Math.Min(lado - 1, (y + RaioNevoa) / CasaNevoa); cy++)
                    {
                        var dx = (cx * CasaNevoa) + (CasaNevoa / 2) - x;
                        var dy = (cy * CasaNevoa) + (CasaNevoa / 2) - y;
                        if (!this._nevoa[cx, cy] && (dx * dx) + (dy * dy) <= (RaioNevoa + 2) * (RaioNevoa + 2))
                        {
                            this._nevoa[cx, cy] = true;
                            mudou = true;
                        }
                    }
                }
            }

            if (mudou)
            {
                this._nevoaVersao++;
            }
        }
    }

    /// <summary>
    /// C2 FA 24: andar (1 a 3) e 512 bytes, um bit por casa de 4x4 tiles (bit = cy * 64 + cx, cx = x / 4, cy = y / 4;
    /// 1 = revelada).
    /// </summary>
    private byte[] PacoteNevoa()
    {
        const int lado = 256 / CasaNevoa;
        var b = new byte[6 + (lado * lado / 8)];
        b[0] = 0xC2;
        b[1] = (byte)(b.Length >> 8);
        b[2] = (byte)b.Length;
        b[3] = 0xFA;
        b[4] = 0x24;
        b[5] = (byte)(this._etapa + 1);
        lock (this._nevoa)
        {
            for (var cx = 0; cx < lado; cx++)
            {
                for (var cy = 0; cy < lado; cy++)
                {
                    if (this._nevoa[cx, cy])
                    {
                        var i = (cy * lado) + cx;
                        b[6 + (i >> 3)] |= (byte)(1 << (i & 7));
                    }
                }
            }
        }

        return b;
    }

    /// <summary>
    /// Uma caixa: numero no grupo 14 e nivel (Kundun e Weapon +N = 7 + N; Necklace 0).
    /// </summary>
    internal sealed record Caixa(short Numero, byte Nivel);

    /// <summary>
    /// Subchefe ou boss: monstro (914 a 923), nome, vida e as caixas que solta.
    /// </summary>
    internal sealed record Chefe(short Monstro, string Nome, int Vida, params Caixa[] Caixas);

    /// <summary>
    /// Uma etapa: monstros das hordas, tamanho de cada horda, em qual horda nascem os subchefes, vida dos monstros
    /// da horda, subchefes e boss.
    /// </summary>
    internal sealed record Etapa(string Nome, short[] Monstros, int[] Hordas, int HordaSubchefes, int VidaHorda, Chefe[] Subchefes, Chefe Boss);

    /// <summary>
    /// Grupo de drop excelente (o formato da Box +5) so com as pecas do set.
    /// </summary>
    private sealed class GrupoSet : ItemDropItemGroup
    {
        public GrupoSet(IEnumerable<ItemDefinition> itens)
        {
            this.PossibleItems = itens.ToList();
            this.ItemType = SpecialItemType.Excellent;
            this.Chance = 1;
        }
    }

    /// <summary>
    /// Drop dos subchefes e bosses: so as caixas (cada uma no chao, do dono do golpe final e da party dele).
    /// </summary>
    private sealed class CaixasDrop : IDropGenerator
    {
        private readonly IGameContext _ctx;
        private readonly Caixa[] _caixas;

        public CaixasDrop(IGameContext ctx, Caixa[] caixas)
        {
            this._ctx = ctx;
            this._caixas = caixas;
        }

        public ValueTask<(IEnumerable<Item> Items, uint? Money)> GenerateItemDropsAsync(MonsterDefinition monster, int gainedExperience, Player player)
        {
            var itens = new List<Item>();
            foreach (var c in this._caixas)
            {
                if (this._ctx.Configuration.Items.FirstOrDefault(i => i.Group == 14 && i.Number == c.Numero) is { } def)
                {
                    itens.Add(new TemporaryItem { Definition = def, Level = c.Nivel, Durability = 1 });
                }
            }

            return ValueTask.FromResult<(IEnumerable<Item>, uint?)>((itens, null));
        }

        public Item? GenerateItemDrop(DropItemGroup group) => this._ctx.DropGenerator.GenerateItemDrop(group);

        public (Item? Item, uint? Money, ItemDropEffect DropEffect) GenerateItemDrop(IEnumerable<DropItemGroup> groups) => this._ctx.DropGenerator.GenerateItemDrop(groups);
    }

    /// <summary>
    /// O golpe da Sephora (<see cref="GolpeBoss"/>: mesmas areas e mesmos pacotes C1 FA 03/04), mas quem fica na area
    /// perde 50% da vida maxima (nunca morre do golpe).
    /// </summary>
    private sealed class GolpeDungeon
    {
        private readonly Monster _boss;
        private readonly bool _mata;   // Hardcore: o golpe mata, como o da Sephora
        private DateTime? _proximo;
        private int _tipo;
        private int _correndo;

        public GolpeDungeon(Monster boss, bool mata)
        {
            this._mata = mata;
            this._boss = boss;
        }

        public void Parar() => this._proximo = null;

        public void Passo(IReadOnlyList<Player> perto, Func<Player, byte[], ValueTask> enviar)
        {
            var agora = DateTime.UtcNow;
            this._proximo ??= agora + GolpeBoss.Primeiro;
            if (agora < this._proximo || Interlocked.Exchange(ref this._correndo, 1) == 1)
            {
                return;
            }

            this._proximo = agora + GolpeBoss.Intervalo;
            var tipo = (this._tipo++ % 3) + 1;
            _ = this.GolpeAsync(tipo, perto, enviar);
        }

        private static byte Limite(double v) => (byte)Math.Clamp((int)Math.Round(v), 0, 255);

        private (TimeSpan Espera, List<GolpeBoss.Area> Areas) Montar(int tipo, IReadOnlyList<Player> perto)
        {
            var c = this._boss.Position;
            var areas = new List<GolpeBoss.Area>();
            switch (tipo)
            {
                case 1:
                    foreach (var p in perto.Where(p => p.IsAlive).OrderBy(_ => Random.Shared.Next()).Take(4))
                    {
                        areas.Add(new GolpeBoss.Area(p.Position.X, p.Position.Y, 0, 3, false));
                    }

                    return (TimeSpan.FromSeconds(3), areas);
                case 2:
                    areas.Add(new GolpeBoss.Area(c.X, c.Y, 3, 9, false));
                    return (TimeSpan.FromSeconds(3.5), areas);
                default:
                    areas.Add(new GolpeBoss.Area(c.X, c.Y, 0, 10, false));
                    var g = Random.Shared.NextDouble() * Math.PI * 2;
                    for (var i = 0; i < 2; i++)
                    {
                        var a = g + (i * Math.PI) + ((Random.Shared.NextDouble() - 0.5) * 1.2);
                        var r = 5 + (Random.Shared.NextDouble() * 2);
                        areas.Add(new GolpeBoss.Area(Limite(c.X + (Math.Cos(a) * r)), Limite(c.Y + (Math.Sin(a) * r)), 0, 2, true));
                    }

                    return (TimeSpan.FromSeconds(4), areas);
            }
        }

        private async Task GolpeAsync(int tipo, IReadOnlyList<Player> perto, Func<Player, byte[], ValueTask> enviar)
        {
            try
            {
                var (espera, areas) = this.Montar(tipo, perto);
                if (areas.Count == 0)
                {
                    return;
                }

                var aviso = GolpeBoss.Pacote(0x03, this._boss.Id, tipo, espera, areas);
                foreach (var p in perto)
                {
                    await enviar(p, aviso).ConfigureAwait(false);
                }

                await Task.Delay(espera).ConfigureAwait(false);
                if (!this._boss.IsAlive || this._boss.CurrentMap is not { } mapa)
                {
                    return;
                }

                var agora = mapa.GetAttackablesInRange(this._boss.Position, DisputaDano.AlcanceBarra).OfType<Player>().ToList();
                var impacto = GolpeBoss.Pacote(0x04, this._boss.Id, tipo, TimeSpan.Zero, areas);
                foreach (var p in agora)
                {
                    await enviar(p, impacto).ConfigureAwait(false);
                }

                foreach (var p in agora.Where(p => p.IsAlive && p.CurrentMap == mapa && GolpeBoss.Dentro(p.Position, areas)))
                {
                    if (this._mata)
                    {
                        p.Logger.LogInformation("DUNGEON golpe {0} em {1}: Hardcore, morreu", tipo, p.Name);
                        await p.KillInstantlyAsync().ConfigureAwait(false);
                    }
                    else if (p.Attributes is { } at)
                    {
                        at[Stats.CurrentHealth] = Math.Max(at[Stats.CurrentHealth] - (at[Stats.MaximumHealth] * 0.5f), 1);
                        p.Logger.LogInformation("DUNGEON golpe {0} em {1}: vida {2}/{3}", tipo, p.Name, at[Stats.CurrentHealth], at[Stats.MaximumHealth]);
                    }
                }
            }
            catch
            {
                // o proximo golpe tenta de novo
            }
            finally
            {
                Interlocked.Exchange(ref this._correndo, 0);
            }
        }
    }
}
