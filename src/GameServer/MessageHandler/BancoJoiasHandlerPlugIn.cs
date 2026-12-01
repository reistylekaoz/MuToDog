// <copyright file="BancoJoiasHandlerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameServer.MessageHandler;

using System.Buffers.Binary;
using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Resets;
using Microsoft.Extensions.Logging;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// estudo (10/11/2026): bau de joias (GameLogic/BancoJoias). Cliente manda C1 FB:
/// 00 pede o saldo; 01 [slot] guarda a pilha da mochila; 02 [grupo, numero LE16, qtd LE32] retira;
/// 03 [slot, qtd] separa a pilha; 04 agrupa as joias da mochila (botao Agrupar). Depois de 00, 01 e 02 o servidor responde C1 FB 00 [n] + n x [grupo, numero LE16, qtd LE32]
/// (a ultima linha e a TDC, grupo 255 numero 255).
/// Mercado (GameLogic/MercadoJoias): 10 [slot, moeda grupo, moeda numero LE16, preco LE32] vende; 11 [id LE32] cancela;
/// 12 pede a lista; 13 [id LE32] retira uma entrega; 14 pede o passe do site (resposta C1 FB 14 + 24 letras).
/// Depois de 10 a 13 vai C2 FB 10 [n ofertas, n entregas] + ofertas (id LE32, moeda grupo, numero LE16, preco LE32, 12 bytes)
/// + entregas (id LE32, motivo 1 compra 2 cancelada, 12 bytes).
/// Eventos (GameLogic/AgendaEventos, tecla H): 20 pede; resposta C2 FB 20 [n] + n x [tipo, duracao LE16, nivel min LE16,
/// nivel max LE16, n horas, horas LE16 (minutos do dia, UTC)].
/// Main quests (GameLogic/QuestsMain, 11/11): 30 pede o estado; 31 [cadeia] aceita; 32 [cadeia] entrega; 33 [cadeia] abandona.
/// Alma (GameLogic/Alma, 12/11): 50 pede o estado; 51 [elemento, qtd] poe pontos; 52 [0 zen, 1 joias] refaz.
/// Dragon Spirit (GameLogic/Spirit, 13/11): 60 [slot] pede a ficha; 61 [slot] conserta com zen.
/// Aura por forca (GameLogic/AuraForca, 14/11): so do servidor, C1 FB 70 [id BE16, degrau, GS LE16].
/// </summary>
[PlugIn]
[Guid("3F1C9A57-8E2B-4D6A-B0C4-7A19E5D2F801")]
internal sealed class BancoJoiasHandlerPlugIn : IPacketHandlerPlugIn
{
    /// <summary>Codigo do pacote (livre nos dois sentidos no S6 do OpenMU).</summary>
    public const byte Codigo = 0xFB;

    /// <inheritdoc/>
    public bool IsEncryptionExpected => false;

    /// <inheritdoc/>
    public byte Key => Codigo;

    /// <inheritdoc/>
    public async ValueTask HandlePacketAsync(Player player, Memory<byte> packet)
    {
        if (packet.Length < 4 || player.PlayerState.CurrentState != PlayerState.EnteredWorld)
        {
            return;
        }

        try
        {
            switch (packet.Span[3])
            {
                case 0x01 when packet.Length >= 5:
                    await BancoJoias.DepositarAsync(player, packet.Span[4]).ConfigureAwait(false);
                    break;
                case 0x02 when packet.Length >= 11:
                    await BancoJoias.RetirarAsync(
                        player,
                        packet.Span[4],
                        BinaryPrimitives.ReadInt16LittleEndian(packet.Span[5..]),
                        BinaryPrimitives.ReadUInt32LittleEndian(packet.Span[7..])).ConfigureAwait(false);
                    break;
                case 0x03 when packet.Length >= 6:
                    await BancoJoias.SepararAsync(player, packet.Span[4], packet.Span[5]).ConfigureAwait(false);
                    return;
                case 0x04:
                    await BancoJoias.AgruparAsync(player).ConfigureAwait(false);
                    return;
                case 0x00:
                    break;
                case 0x10 when packet.Length >= 12:
                    await AvisarAsync(player, await VenderAsync(player, packet).ConfigureAwait(false)).ConfigureAwait(false);
                    await EnviarMercadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x11 when packet.Length >= 8:
                    await AvisarAsync(player, await MercadoJoias.CancelarAsync(player, BinaryPrimitives.ReadUInt32LittleEndian(packet.Span[4..])).ConfigureAwait(false)).ConfigureAwait(false);
                    await EnviarMercadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x12:
                    await EnviarMercadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x13 when packet.Length >= 8:
                    await AvisarAsync(player, await MercadoJoias.RetirarAsync(player, BinaryPrimitives.ReadUInt32LittleEndian(packet.Span[4..])).ConfigureAwait(false)).ConfigureAwait(false);
                    await EnviarMercadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x14:
                    await EnviarPasseAsync(player).ConfigureAwait(false);
                    return;
                case 0x20:
                    await EnviarEventosAsync(player).ConfigureAwait(false);
                    return;
                case 0x30:
                    await QuestsMain.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x34:
                    await GrandResetAction.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x35:
                    await new ResetCharacterAction(player).ResetCharacterAsync().ConfigureAwait(false);
                    await GrandResetAction.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x36:
                    await new GrandResetAction().GrandResetAsync(player).ConfigureAwait(false);
                    await GrandResetAction.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x40:
                    await Colecoes.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x41 when packet.Length >= 5:
                    if (await Colecoes.EntregarAsync(player, packet.Span[4]).ConfigureAwait(false) is { } erroColecao)
                    {
                        await AvisarAsync(player, erroColecao).ConfigureAwait(false);
                        if (GameLogic.NPC.DisputaDano.EnviarCru is { } enviarColecao)
                        {
                            await enviarColecao(player, [0xC1, 7, 0xFB, 0x42, 0, 0, 0]).ConfigureAwait(false);
                        }
                    }

                    await Colecoes.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x43 when packet.Length >= 6:
                    if (await Colecoes.ComprarAsync(player, packet.Span[4], packet.Span[5]).ConfigureAwait(false) is { } erroCompra)
                    {
                        await AvisarAsync(player, erroCompra).ConfigureAwait(false);
                        if (GameLogic.NPC.DisputaDano.EnviarCru is { } enviarCompra)
                        {
                            await enviarCompra(player, [0xC1, 7, 0xFB, 0x42, 0, 0, 0]).ConfigureAwait(false);
                        }
                    }

                    await Colecoes.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x50:
                    await Alma.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x60 when packet.Length >= 5:
                    await Spirit.EnviarAsync(player, packet.Span[4]).ConfigureAwait(false);
                    return;
                case 0x61 when packet.Length >= 5:
                    await AvisarAsync(player, await Spirit.ConsertarAsync(player, packet.Span[4]).ConfigureAwait(false)).ConfigureAwait(false);
                    await Spirit.EnviarAsync(player, packet.Span[4]).ConfigureAwait(false);
                    return;
                case 0x51 when packet.Length >= 6:
                    await AvisarAsync(player, await Alma.PorAsync(player, packet.Span[4], packet.Span[5]).ConfigureAwait(false)).ConfigureAwait(false);
                    await Alma.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case 0x52 when packet.Length >= 5:
                    await AvisarAsync(player, await Alma.RefazerAsync(player, packet.Span[4] == 1).ConfigureAwait(false)).ConfigureAwait(false);
                    await Alma.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                case >= 0x31 and <= 0x33 when packet.Length >= 5:
                    var id = packet.Span[4];
                    var erro = packet.Span[3] switch
                    {
                        0x31 => await QuestsMain.AceitarAsync(player, id).ConfigureAwait(false),
                        0x32 => await QuestsMain.EntregarAsync(player, id).ConfigureAwait(false),
                        _ => await QuestsMain.AbandonarAsync(player, id).ConfigureAwait(false),
                    };
                    await AvisarAsync(player, erro).ConfigureAwait(false);
                    await QuestsMain.EnviarEstadoAsync(player).ConfigureAwait(false);
                    return;
                default:
                    return;
            }

            await EnviarSaldoAsync(player).ConfigureAwait(false);
        }
        catch (Exception e)
        {
            player.Logger.LogError(e, "Bau de joias falhou");
            await player.ShowBlueMessageAsync("O bau de joias nao respondeu agora. Tente de novo.").ConfigureAwait(false);
        }
    }

    private static async ValueTask EnviarSaldoAsync(Player player)
    {
        if (player.Account?.LoginName is not { } conta || GameLogic.NPC.DisputaDano.EnviarCru is not { } enviar)
        {
            return;
        }

        var saldo = await BancoJoias.SaldoAsync(conta).ConfigureAwait(false);
        var moedas = BancoJoias.Joias.Append((MercadoJoias.TdcGrupo, MercadoJoias.TdcNumero)).ToArray();
        var n = moedas.Length;
        var b = new byte[5 + (n * 7)];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = Codigo;
        b[3] = 0x00;
        b[4] = (byte)n;
        for (var i = 0; i < n; i++)
        {
            var (g, num) = moedas[i];
            var o = 5 + (i * 7);
            b[o] = g;
            BinaryPrimitives.WriteInt16LittleEndian(b.AsSpan(o + 1), num);
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(o + 3), (uint)Math.Min(uint.MaxValue, saldo.GetValueOrDefault((g, num))));
        }

        await enviar(player, b).ConfigureAwait(false);
    }

    private static async ValueTask AvisarAsync(Player player, string? erro)
    {
        if (erro is not null)
        {
            await player.ShowBlueMessageAsync(erro).ConfigureAwait(false);
        }
    }

    private static async ValueTask<string?> VenderAsync(Player player, Memory<byte> packet)
    {
        var slot = packet.Span[4];
        if (player.Inventory?.GetItem(slot) is not { } item)
        {
            return "So item da mochila entra no mercado.";
        }

        // sempre os 12 bytes do S6, seja qual for o cliente de quem vende (20/11, rodada 15 do MuMain): o MuMain fala
        // o ItemSerializerExtended (15 bytes, outra ordem) e o site (dica_cli.gd) e as listas so leem o do S6
        var serializador = new RemoteView.ItemSerializer();
        var bytes = new byte[serializador.NeededSpace];
        serializador.SerializeItem(bytes, item);
        return await MercadoJoias.VenderAsync(
            player,
            slot,
            packet.Span[5],
            BinaryPrimitives.ReadInt16LittleEndian(packet.Span[6..]),
            BinaryPrimitives.ReadUInt32LittleEndian(packet.Span[8..]),
            bytes).ConfigureAwait(false);
    }

    private static async ValueTask EnviarMercadoAsync(Player player)
    {
        if (player.Account?.LoginName is not { } conta || GameLogic.NPC.DisputaDano.EnviarCru is not { } enviar)
        {
            return;
        }

        var (ofertas, entregas) = await MercadoJoias.ListaAsync(conta).ConfigureAwait(false);
        entregas = entregas.Take(60).ToList();
        var b = new byte[7 + (ofertas.Count * 23) + (entregas.Count * 17)];
        b[0] = 0xC2;
        BinaryPrimitives.WriteUInt16BigEndian(b.AsSpan(1), (ushort)b.Length);
        b[3] = Codigo;
        b[4] = 0x10;
        b[5] = (byte)ofertas.Count;
        var o = 7;
        b[6] = (byte)entregas.Count;
        foreach (var x in ofertas)
        {
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(o), (uint)x.Id);
            b[o + 4] = x.MoedaGrupo;
            BinaryPrimitives.WriteInt16LittleEndian(b.AsSpan(o + 5), x.MoedaNumero);
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(o + 7), (uint)Math.Min(uint.MaxValue, x.Preco));
            x.Bytes.AsSpan(0, Math.Min(12, x.Bytes.Length)).CopyTo(b.AsSpan(o + 11));
            o += 23;
        }

        foreach (var x in entregas)
        {
            BinaryPrimitives.WriteUInt32LittleEndian(b.AsSpan(o), (uint)x.Id);
            b[o + 4] = (byte)(x.Estado == "compra" ? 1 : 2);
            x.Bytes.AsSpan(0, Math.Min(12, x.Bytes.Length)).CopyTo(b.AsSpan(o + 5));
            o += 17;
        }

        await enviar(player, b).ConfigureAwait(false);
    }

    private static async ValueTask EnviarPasseAsync(Player player)
    {
        if (player.Account?.LoginName is null || GameLogic.NPC.DisputaDano.EnviarCru is not { } enviar)
        {
            return;
        }

        var codigo = await MercadoJoias.PasseAsync(player).ConfigureAwait(false);
        var b = new byte[4 + codigo.Length];
        b[0] = 0xC1;
        b[1] = (byte)b.Length;
        b[2] = Codigo;
        b[3] = 0x14;
        System.Text.Encoding.ASCII.GetBytes(codigo).CopyTo(b, 4);
        await enviar(player, b).ConfigureAwait(false);
    }

    private static async ValueTask EnviarEventosAsync(Player player)
    {
        if (GameLogic.NPC.DisputaDano.EnviarCru is not { } enviar)
        {
            return;
        }

        var lista = await AgendaEventos.ListaAsync().ConfigureAwait(false);
        var b = new byte[6 + lista.Sum(e => 8 + (2 * e.Horas.Count))];
        b[0] = 0xC2;
        BinaryPrimitives.WriteUInt16BigEndian(b.AsSpan(1), (ushort)b.Length);
        b[3] = Codigo;
        b[4] = 0x20;
        b[5] = (byte)lista.Count;
        var o = 6;
        foreach (var e in lista)
        {
            b[o] = e.Tipo;
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(o + 1), (ushort)e.Duracao);
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(o + 3), (ushort)e.NivelMinimo);
            BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(o + 5), (ushort)e.NivelMaximo);
            b[o + 7] = (byte)e.Horas.Count;
            o += 8;
            foreach (var h in e.Horas)
            {
                BinaryPrimitives.WriteUInt16LittleEndian(b.AsSpan(o), (ushort)h);
                o += 2;
            }
        }

        await enviar(player, b).ConfigureAwait(false);
    }
}
