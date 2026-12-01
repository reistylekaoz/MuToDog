// <copyright file="ItemPersonal.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Threading;
using System.Collections.Concurrent;
using System.Data.Common;
using MUnique.OpenMU.Persistence;

/// <summary>
/// Estudo (16/11/2026, pedido do Murilo): item Personal, vinculado a conta. "crie também um sistema de item personal,
/// que não pode ser transferido de conta, ele terá um cadeado no canto esquerdo dele no inventário".
/// A marca e o id do item em estudo.item_personal (sobrevive a reinicio e a mover entre slots, bau e personagens da
/// mesma conta, porque o item e o mesmo). Recusa: troca, largar no chao, loja pessoal e mercado jogador pra jogador.
/// Pode: bau da conta, personagens da mesma conta, vender pro NPC e destruir.
/// Pra marcar outro item ou drop: <c>await ItemPersonal.MarcarAsync(item)</c> depois do item estar salvo.
/// O cliente sabe quais sao pelo C2 FA 23 (<see cref="PacoteAsync"/>).
/// </summary>
public static class ItemPersonal
{
    /// <summary>
    /// Texto da recusa (mensagem azul) e do tooltip.
    /// </summary>
    public const string Recusa = "Item Personal: nao pode ser transferido para outra conta.";

    private static readonly ConcurrentDictionary<Guid, byte> Ids = new();
    private static int _carregado;

    /// <summary>
    /// Se o item e Personal.
    /// </summary>
    /// <param name="item">O item.</param>
    /// <returns>Se e Personal.</returns>
    public static bool E(Item? item)
    {
        if (item is null)
        {
            return false;
        }

        Carregar();
        return Ids.ContainsKey(item.GetId());
    }

    /// <summary>
    /// Marca o item como Personal (o item ja tem que estar salvo, com id).
    /// </summary>
    /// <param name="item">O item.</param>
    public static async ValueTask MarcarAsync(Item item)
    {
        Carregar();
        var id = item.GetId();
        Ids[id] = 0;
        await using var c = await AbrirAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "insert into estudo.item_personal (item) values (@i) on conflict do nothing";
        var p = cmd.CreateParameter();
        p.ParameterName = "i";
        p.Value = id;
        cmd.Parameters.Add(p);
        await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
    }

    /// <summary>
    /// C2 FA 23: os slots Personal da mochila (0) e do bau (1) do jogador: [n (2 bytes)] e depois [lugar, slot] de cada.
    /// </summary>
    /// <param name="player">O jogador.</param>
    /// <returns>O pacote.</returns>
    public static byte[] Pacote(Player player)
    {
        var lista = new List<(byte, byte)>();
        foreach (var (lugar, guarda) in new[] { ((byte)0, player.Inventory), ((byte)1, player.Vault) })
        {
            if (guarda is null)
            {
                continue;
            }

            foreach (var item in guarda.Items)
            {
                if (E(item))
                {
                    lista.Add((lugar, item.ItemSlot));
                }
            }
        }

        var b = new byte[7 + (lista.Count * 2)];
        b[0] = 0xC2;
        b[1] = (byte)(b.Length >> 8);
        b[2] = (byte)b.Length;
        b[3] = 0xFA;
        b[4] = 0x23;
        b[5] = (byte)(lista.Count >> 8);
        b[6] = (byte)lista.Count;
        for (var k = 0; k < lista.Count; k++)
        {
            b[7 + (k * 2)] = lista[k].Item1;
            b[8 + (k * 2)] = lista[k].Item2;
        }

        return b;
    }

    /// <summary>
    /// Manda o C2 FA 23 pro jogador (se o canal cru existe).
    /// </summary>
    /// <param name="player">O jogador.</param>
    public static async ValueTask PacoteAsync(Player player)
    {
        if (NPC.DisputaDano.EnviarCru is { } enviar)
        {
            await enviar(player, Pacote(player)).ConfigureAwait(false);
        }
    }

    private static void Carregar()
    {
        if (Interlocked.Exchange(ref _carregado, 1) == 1)
        {
            return;
        }

        try
        {
            using var c = AbrirAsync().AsTask().GetAwaiter().GetResult();
            using var cmd = c.CreateCommand();
            cmd.CommandText = "select item from estudo.item_personal";
            using var r = cmd.ExecuteReader();
            while (r.Read())
            {
                Ids[r.GetGuid(0)] = 0;
            }
        }
        catch
        {
            _carregado = 0;
        }
    }

    internal static async ValueTask<DbConnection> AbrirAsync()
    {
        var c = DbProviderFactories.GetFactory("Npgsql").CreateConnection()!;
        c.ConnectionString = BancoJoias.Conexao ?? throw new InvalidOperationException("BancoJoias.Conexao nao foi definida");
        await c.OpenAsync().ConfigureAwait(false);
        await using var cmd = c.CreateCommand();
        cmd.CommandText = "create schema if not exists estudo; create table if not exists estudo.item_personal (item uuid primary key, em timestamptz not null default now());";
        await cmd.ExecuteNonQueryAsync().ConfigureAwait(false);
        return c;
    }
}
