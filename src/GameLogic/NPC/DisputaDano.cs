// <copyright file="DisputaDano.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.NPC;

using System.Text;
using System.Threading;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.Pathfinding;

/// <summary>
/// Estudo (06/11/2026, pedido do Murilo): disputa de dano dos bosses da casa (a Sephora). Quem tem mais dano
/// acumulado tem o direito ao drop. Morreu, ou ficou mais de <see cref="TempoLonge"/> longe do boss (mais de
/// <see cref="Longe"/> tiles ou fora do mapa), perde o dano acumulado e o segundo colocado assume.
/// Os clientes perto do boss recebem C1 FA 01 (barra do topo) a cada meio segundo e C1 FA 02 quando acaba.
/// </summary>
public sealed class DisputaDano : IDisposable
{
    /// <summary>
    /// Tiles a partir dos quais o jogador conta como longe do boss.
    /// </summary>
    public const int Longe = 15;

    /// <summary>
    /// Tiles em volta do boss em que o cliente recebe a barra.
    /// </summary>
    public const int AlcanceBarra = 20;

    /// <summary>
    /// Tiles do ponto de nascer a partir dos quais o boss larga o alvo e volta (ninguem arrasta ele pelo mapa).
    /// </summary>
    public const int Coleira = 12;

    /// <summary>
    /// Tiles do ponto de nascer que ja contam como em casa.
    /// </summary>
    public const int PertoDeCasa = 2;

    /// <summary>
    /// Numeros dos monstros que tem disputa de dano (900 = Sephora) e mais os do bosses.json do lado do servidor
    /// (08/11: os dourados marcados como boss no painel, ferramentas/painel_dourados.py).
    /// </summary>
    public static readonly HashSet<short> Bosses = LerBosses();

    /// <summary>
    /// Os bosses grandes que sempre tem a barra do topo (rodada 30): Sephora, os 7 reflexos do Kundun (Kalima 1 a 7),
    /// Selupan, Balgass, Erohim, Red Dragon e White Wizard. Medusa e Death King ainda nao tem monstro no servidor.
    /// Os dourados das invasoes entram pelo bosses.json (ferramentas/painel_dourados.py).
    /// Declarado antes de <see cref="Bosses"/> nao vale: campo estatico inicializa na ordem do texto, e o LerBosses
    /// precisa dele. Por isso e um metodo (abaixo), nao um campo.
    /// </summary>
    public static short[] BossesGrandes =>
        new short[] { 900, 161, 181, 189, 197, 267, 338, 275, 459, 349, 295, 44, 135 };

    /// <summary>
    /// Os bosses que tambem tem o golpe especial (so a Sephora).
    /// </summary>
    public static readonly HashSet<short> ComGolpe = new() { 900 };

    /// <summary>
    /// Tempo longe que zera o dano.
    /// </summary>
    public static readonly TimeSpan TempoLonge = TimeSpan.FromSeconds(5);

    private static readonly TimeSpan Intervalo = TimeSpan.FromMilliseconds(500);

    private readonly AttackableNpcBase _boss;
    private readonly object _trava = new();
    private readonly Dictionary<Player, Entrada> _danos = new();
    private readonly GolpeBoss? _golpe;
    private Timer? _relogio;
    private int _rodando;

    /// <summary>
    /// Initializes a new instance of the <see cref="DisputaDano"/> class.
    /// </summary>
    /// <param name="boss">O boss.</param>
    public DisputaDano(AttackableNpcBase boss)
    {
        this._boss = boss;
        this._golpe = ComGolpe.Contains(boss.Definition.Number) ? new GolpeBoss(boss) : null;
    }

    /// <summary>
    /// Gets or sets o envio de bytes crus pro cliente do jogador (o GameServer liga no RemotePlayer).
    /// </summary>
    public static Func<Player, byte[], ValueTask>? EnviarCru { get; set; }

    /// <summary>
    /// Gets o jogador com mais dano acumulado agora (null sem disputa).
    /// </summary>
    public Player? Lider
    {
        get
        {
            lock (this._trava)
            {
                return this.Ordem().FirstOrDefault().Key;
            }
        }
    }

    private static HashSet<short> LerBosses()
    {
        var lista = new HashSet<short>(BossesGrandes);
        var arquivo = System.IO.Path.Combine(AppContext.BaseDirectory, "bosses.json");
        try
        {
            if (System.IO.File.Exists(arquivo))
            {
                foreach (var n in System.Text.Json.JsonSerializer.Deserialize<short[]>(System.IO.File.ReadAllText(arquivo)) ?? [])
                {
                    lista.Add(n);
                }
            }
        }
        catch (Exception)
        {
            // arquivo quebrado: fica so a Sephora
        }

        return lista;
    }

    /// <summary>
    /// O ponto onde o boss nasce (o meio da area de spawn).
    /// </summary>
    /// <param name="npc">O boss.</param>
    /// <returns>O ponto.</returns>
    public static Point Casa(NonPlayerCharacter npc)
    {
        var a = npc.SpawnArea;
        return new Point((byte)((a.X1 + a.X2) / 2), (byte)((a.Y1 + a.Y2) / 2));
    }

    /// <summary>
    /// Soma o dano de um golpe.
    /// </summary>
    /// <param name="jogador">Quem bateu (ou o dono do bicho que bateu).</param>
    /// <param name="dano">O dano.</param>
    public void Registrar(Player jogador, uint dano)
    {
        if (dano == 0)
        {
            return;
        }

        lock (this._trava)
        {
            if (!this._danos.TryGetValue(jogador, out var e))
            {
                e = new Entrada { Nome = jogador.Name };
                this._danos[jogador] = e;
            }

            e.Dano += dano;
            e.LongeDesde = null;
            this._relogio ??= new Timer(_ => this.Passo(), null, TimeSpan.Zero, Intervalo);
        }
    }

    /// <summary>
    /// Boss morreu: avisa o vencedor e limpa.
    /// </summary>
    /// <param name="vencedor">Quem ficou com o drop.</param>
    public async ValueTask EncerrarAsync(Player? vencedor)
    {
        var quem = this.Perto();
        this.Parar();
        var pacote = Fim(this._boss.Id, 0, vencedor?.Name ?? string.Empty);
        foreach (var p in quem)
        {
            await Enviar(p, pacote).ConfigureAwait(false);
        }
    }

    /// <inheritdoc />
    public void Dispose()
    {
        this.Parar();
    }

    /// <summary>
    /// C1 FA 01: id do boss, numero, vida, vida maxima, dano do lider, meu dano, minha posicao (0 fora), quantos
    /// na disputa e o nome do lider (10 bytes).
    /// </summary>
    internal static byte[] Barra(ushort id, short numero, int vida, int vidaMax, long danoLider, long meuDano, int posicao, int quantos, string lider)
    {
        var b = new byte[36];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = 0xFA;
        b[3] = 0x01;
        BitConverter.TryWriteBytes(b.AsSpan(4), id);
        BitConverter.TryWriteBytes(b.AsSpan(6), numero);
        BitConverter.TryWriteBytes(b.AsSpan(8), Math.Max(0, vida));
        BitConverter.TryWriteBytes(b.AsSpan(12), Math.Max(1, vidaMax));
        BitConverter.TryWriteBytes(b.AsSpan(16), (uint)Math.Min(danoLider, uint.MaxValue));
        BitConverter.TryWriteBytes(b.AsSpan(20), (uint)Math.Min(meuDano, uint.MaxValue));
        b[24] = (byte)Math.Min(posicao, 255);
        b[25] = (byte)Math.Min(quantos, 255);
        Nome(lider, b.AsSpan(26, 10));
        return b;
    }

    /// <summary>
    /// C1 FA 02: id do boss, resultado (0 morreu, 1 ninguem mais na disputa) e o nome do vencedor (10 bytes).
    /// </summary>
    internal static byte[] Fim(ushort id, byte resultado, string vencedor)
    {
        var b = new byte[17];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = 0xFA;
        b[3] = 0x02;
        BitConverter.TryWriteBytes(b.AsSpan(4), id);
        b[6] = resultado;
        Nome(vencedor, b.AsSpan(7, 10));
        return b;
    }

    private static void Nome(string nome, Span<byte> destino)
    {
        var bytes = Encoding.UTF8.GetBytes(nome);
        bytes.AsSpan(0, Math.Min(bytes.Length, destino.Length)).CopyTo(destino);
    }

    private static async ValueTask Enviar(Player p, byte[] pacote)
    {
        if (EnviarCru is { } enviar)
        {
            try
            {
                await enviar(p, pacote).ConfigureAwait(false);
            }
            catch
            {
                // conexao caiu: a proxima rodada tira ele
            }
        }
    }

    // do maior dano pro menor
    private IEnumerable<KeyValuePair<Player, Entrada>> Ordem() => this._danos.OrderByDescending(kv => kv.Value.Dano);

    private List<Player> Perto()
    {
        if (this._boss.CurrentMap is not { } mapa)
        {
            return new List<Player>();
        }

        return mapa.GetAttackablesInRange(this._boss.Position, AlcanceBarra).OfType<Player>().ToList();
    }

    private void Parar()
    {
        lock (this._trava)
        {
            this._relogio?.Dispose();
            this._relogio = null;
            this._danos.Clear();
        }
    }

    private void PararRelogio()
    {
        lock (this._trava)
        {
            this._relogio?.Dispose();
            this._relogio = null;
        }
    }

    // a cada meio segundo: tira quem morreu ou ficou longe demais e manda a barra pra quem esta perto
    private void Passo()
    {
        if (Interlocked.Exchange(ref this._rodando, 1) == 1)
        {
            return;
        }

        _ = this.PassoAsync();
    }

    private async Task PassoAsync()
    {
        try
        {
            if (!this._boss.IsAlive)
            {
                return;
            }

            var agora = DateTime.UtcNow;
            List<KeyValuePair<Player, Entrada>> ordem;
            lock (this._trava)
            {
                foreach (var (p, e) in this._danos.ToList())
                {
                    // saiu do jogo ou morreu: perde na hora (quem saiu nem pode pegar o drop)
                    if (!p.IsConnected || p.SelectedCharacter is null)
                    {
                        this._danos.Remove(p);
                        continue;
                    }

                    var noMapa = p.CurrentMap == this._boss.CurrentMap;
                    if (!p.IsAlive && noMapa)
                    {
                        this._danos.Remove(p);
                        continue;
                    }

                    var longe = !noMapa || p.Position.EuclideanDistanceTo(this._boss.Position) > Longe;
                    if (!longe)
                    {
                        e.LongeDesde = null;
                    }
                    else if (e.LongeDesde is null)
                    {
                        e.LongeDesde = agora;
                    }
                    else if (agora - e.LongeDesde.Value > TempoLonge)
                    {
                        this._danos.Remove(p);
                    }
                }

                ordem = this.Ordem().ToList();
            }

            var perto = this.Perto();
            if (ordem.Count == 0)
            {
                this._golpe?.Parar();
                this.PararRelogio();
                var fim = Fim(this._boss.Id, 1, string.Empty);
                foreach (var p in perto)
                {
                    await Enviar(p, fim).ConfigureAwait(false);
                }

                return;
            }

            // golpe especial (07/11/2026): a cada 15 s de luta ela marca o chao e quem fica dentro morre
            this._golpe?.Passo(perto, Enviar);
            var lider = ordem[0];
            var vidaMax = (int)this._boss.Attributes[Stats.MaximumHealth];
            foreach (var p in perto)
            {
                var i = ordem.FindIndex(kv => kv.Key == p);
                var pacote = Barra(
                    this._boss.Id,
                    this._boss.Definition.Number,
                    this._boss.Health,
                    vidaMax,
                    lider.Value.Dano,
                    i >= 0 ? ordem[i].Value.Dano : 0,
                    i + 1,
                    ordem.Count,
                    lider.Value.Nome);
                await Enviar(p, pacote).ConfigureAwait(false);
            }
        }
        catch
        {
            // a proxima rodada tenta de novo
        }
        finally
        {
            Interlocked.Exchange(ref this._rodando, 0);
        }
    }

    private sealed class Entrada
    {
        public long Dano { get; set; }

        public string Nome { get; set; } = string.Empty;

        public DateTime? LongeDesde { get; set; }
    }
}
