// <copyright file="GolpeBoss.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.NPC;

using System.Threading;
using MUnique.OpenMU.Pathfinding;

/// <summary>
/// Estudo (07/11/2026, pedido do Murilo): golpes especiais da Sephora. Durante a luta (enquanto a disputa de dano
/// roda), a cada <see cref="Intervalo"/> ela marca areas no chao; quem estiver dentro quando o golpe cai morre.
/// Os tres se revezam:
///  1. Chuva de Cinzas: um circulo embaixo de cada jogador (ate 4), 3 s pra sair.
///  2. Coroa de Chamas: anel em volta dela (de 3 a 9 tiles); quem gruda nela ou foge pra longe escapa.
///  3. Eclipse: tudo em volta dela (10 tiles) queima, menos 2 pocas de luz; 4 s pra entrar numa.
/// C1 FA 03 (aviso) e C1 FA 04 (impacto) pros clientes perto: id do boss, tipo, espera em decimos de segundo,
/// quantas areas e cada area em 5 bytes (x, y, raio de dentro, raio de fora, 1 se for area segura).
/// </summary>
public sealed class GolpeBoss
{
    /// <summary>
    /// Tempo entre um golpe e o proximo.
    /// </summary>
    public static readonly TimeSpan Intervalo = TimeSpan.FromSeconds(15);

    /// <summary>
    /// Tempo de luta antes do primeiro golpe.
    /// </summary>
    public static readonly TimeSpan Primeiro = TimeSpan.FromSeconds(8);

    private readonly AttackableNpcBase _boss;
    private DateTime? _proximo;
    private int _tipo;
    private int _correndo;

    /// <summary>
    /// Initializes a new instance of the <see cref="GolpeBoss"/> class.
    /// </summary>
    /// <param name="boss">O boss.</param>
    public GolpeBoss(AttackableNpcBase boss)
    {
        this._boss = boss;
    }

    /// <summary>
    /// Luta parou: o proximo golpe so conta quando ela recomecar, de novo pela Chuva de Cinzas.
    /// </summary>
    public void Parar()
    {
        this._proximo = null;
        this._tipo = 0;
    }

    /// <summary>
    /// Chamado a cada passo da disputa (meio segundo) enquanto ha luta.
    /// </summary>
    /// <param name="perto">Quem esta perto do boss.</param>
    /// <param name="enviar">Manda os bytes pra um jogador.</param>
    public void Passo(IReadOnlyList<Player> perto, Func<Player, byte[], ValueTask> enviar)
    {
        var agora = DateTime.UtcNow;
        this._proximo ??= agora + Primeiro;
        if (agora < this._proximo || Interlocked.Exchange(ref this._correndo, 1) == 1)
        {
            return;
        }

        this._proximo = agora + Intervalo;
        var tipo = (this._tipo % 3) + 1;
        this._tipo++;
        _ = this.GolpeAsync(tipo, perto, enviar);
    }

    /// <summary>
    /// Quem esta dentro da area que mata (fora das areas seguras).
    /// </summary>
    internal static bool Dentro(Point p, IReadOnlyList<Area> areas)
    {
        var mata = false;
        foreach (var a in areas)
        {
            var d = p.EuclideanDistanceTo(new Point(a.X, a.Y));
            var dentro = d >= a.RaioDentro && d <= a.RaioFora;
            if (dentro && a.Segura)
            {
                return false;
            }

            mata |= dentro && !a.Segura;
        }

        return mata;
    }

    /// <summary>
    /// C1 FA 03/04: id, tipo, espera (decimos de segundo), quantas areas e as areas.
    /// </summary>
    internal static byte[] Pacote(byte sub, ushort id, int tipo, TimeSpan espera, IReadOnlyList<Area> areas)
    {
        var b = new byte[9 + (areas.Count * 5)];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = 0xFA;
        b[3] = sub;
        BitConverter.TryWriteBytes(b.AsSpan(4), id);
        b[6] = (byte)tipo;
        b[7] = (byte)Math.Clamp(espera.TotalMilliseconds / 100, 0, 255);
        b[8] = (byte)areas.Count;
        for (var i = 0; i < areas.Count; i++)
        {
            var a = areas[i];
            var o = 9 + (i * 5);
            b[o] = a.X;
            b[o + 1] = a.Y;
            b[o + 2] = a.RaioDentro;
            b[o + 3] = a.RaioFora;
            b[o + 4] = (byte)(a.Segura ? 1 : 0);
        }

        return b;
    }

    private static byte Limite(int v) => (byte)Math.Clamp(v, 0, 255);

    private (TimeSpan Espera, List<Area> Areas) Montar(int tipo, IReadOnlyList<Player> perto)
    {
        var c = this._boss.Position;
        var areas = new List<Area>();
        switch (tipo)
        {
            case 1:
                foreach (var p in perto.Where(p => p.IsAlive).OrderBy(_ => Random.Shared.Next()).Take(4))
                {
                    areas.Add(new Area(p.Position.X, p.Position.Y, 0, 3, false));
                }

                return (TimeSpan.FromSeconds(3), areas);
            case 2:
                areas.Add(new Area(c.X, c.Y, 3, 9, false));
                return (TimeSpan.FromSeconds(3.5), areas);
            default:
                areas.Add(new Area(c.X, c.Y, 0, 10, false));
                var g = Random.Shared.NextDouble() * Math.PI * 2;
                for (var i = 0; i < 2; i++)
                {
                    var a = g + (i * Math.PI) + ((Random.Shared.NextDouble() - 0.5) * 1.2);
                    var r = 5 + (Random.Shared.NextDouble() * 2);
                    var x = Limite((int)Math.Round(c.X + (Math.Cos(a) * r)));
                    var y = Limite((int)Math.Round(c.Y + (Math.Sin(a) * r)));
                    areas.Add(new Area(x, y, 0, 2, true));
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

            var aviso = Pacote(0x03, this._boss.Id, tipo, espera, areas);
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
            var impacto = Pacote(0x04, this._boss.Id, tipo, TimeSpan.Zero, areas);
            foreach (var p in agora)
            {
                await enviar(p, impacto).ConfigureAwait(false);
            }

            foreach (var p in agora.Where(p => p.IsAlive && p.CurrentMap == mapa && Dentro(p.Position, areas)))
            {
                try
                {
                    await p.KillInstantlyAsync().ConfigureAwait(false);
                }
                catch
                {
                    // saiu no meio: segue com os outros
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

    /// <summary>
    /// Uma area do golpe, em tiles.
    /// </summary>
    internal readonly record struct Area(byte X, byte Y, byte RaioDentro, byte RaioFora, bool Segura);
}
