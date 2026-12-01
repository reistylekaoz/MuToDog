// <copyright file="AgendaEventos.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using System.Data.Common;
using System.Text.Json;

/// <summary>
/// estudo (10/11/2026, pedido do Murilo, "Events Timer" da MuDream na tecla H): os horarios dos eventos como estao
/// no banco agora (Timetable de cada PlugInConfiguration, em UTC, e a faixa de nivel do MiniGameDefinition). Mesma
/// leitura do ferramentas/dados_site.py do site. Guarda 60 s pra nao ler o banco a cada janela aberta.
/// </summary>
public static class AgendaEventos
{
    // TypeId do plugin -> (tipo pro cliente, Type do MiniGameDefinition ou 0)
    private static readonly Dictionary<string, (byte Tipo, int MiniJogo)> Plugins = new()
    {
        { "95e68c14-ad87-4b3c-af46-45b8f1c3bc2a", (0, 2) }, // Blood Castle
        { "61c61a58-211e-4d6a-9ea1-d25e0c4a47c5", (1, 1) }, // Devil Square
        { "3ad96a70-ed24-4979-80b8-169e461e548f", (2, 3) }, // Chaos Castle
        { "6542e452-9780-45b8-85ae-4036422e9a6e", (3, 0) }, // Happy Hour
        { "06d18a9e-2919-4c17-9dbc-6e4f7756495c", (4, 0) }, // Invasao Dourada
        { "548a76cc-242c-441c-bc9d-6c22745a2d72", (5, 0) }, // Dragao Vermelho
        { "4b5d0f55-5b26-4447-b9c0-c272e5d0a141", (6, 0) }, // Mago Branco
        { "a8f3c2d1-9e74-4ecb-8963-08a3697278c4", (7, 6) }, // Torre de Kanturu
        { "945ab955-5837-4477-81df-ee3d1c5f75ea", (8, 0) }, // Invasao dos Goblins (12/11)
    };

    private static (DateTime Quando, List<Evento> Lista)? _cache;

    /// <summary>Um evento: tipo, minutos de duracao, faixa de nivel e as horas de inicio (minutos do dia, UTC).</summary>
    public sealed record Evento(byte Tipo, int Duracao, int NivelMinimo, int NivelMaximo, List<int> Horas);

    /// <summary>Os eventos ligados que tem horario.</summary>
    public static async ValueTask<List<Evento>> ListaAsync()
    {
        if (_cache is { } c && DateTime.UtcNow - c.Quando < TimeSpan.FromSeconds(60))
        {
            return c.Lista;
        }

        var niveis = new Dictionary<int, (int Min, int Max)>();
        var lista = new List<Evento>();
        await using var con = DbProviderFactories.GetFactory("Npgsql").CreateConnection()!;
        con.ConnectionString = BancoJoias.Conexao ?? throw new InvalidOperationException("sem conexao");
        await con.OpenAsync().ConfigureAwait(false);
        await using (var cmd = con.CreateCommand())
        {
            cmd.CommandText = """select "Type", min("MinimumCharacterLevel"), max("MaximumCharacterLevel") from config."MiniGameDefinition" group by 1""";
            await using var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false);
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                niveis[l.GetInt32(0)] = (l.GetInt32(1), l.GetInt32(2));
            }
        }

        await using (var cmd = con.CreateCommand())
        {
            cmd.CommandText = """select "TypeId"::text, "CustomConfiguration" from config."PlugInConfiguration" where "IsActive" and "CustomConfiguration" like '%Timetable%'""";
            await using var l = await cmd.ExecuteReaderAsync().ConfigureAwait(false);
            while (await l.ReadAsync().ConfigureAwait(false))
            {
                if (!Plugins.TryGetValue(l.GetString(0), out var p))
                {
                    continue;
                }

                using var j = JsonDocument.Parse(l.GetString(1));
                var horas = new List<int>();
                if (j.RootElement.TryGetProperty("Timetable", out var t) && t.TryGetProperty("$values", out var vs))
                {
                    foreach (var v in vs.EnumerateArray())
                    {
                        if (TimeSpan.TryParse(v.GetString(), out var h))
                        {
                            horas.Add((int)h.TotalMinutes);
                        }
                    }
                }

                if (horas.Count == 0)
                {
                    continue;
                }

                var dur = j.RootElement.TryGetProperty("TaskDuration", out var d) && TimeSpan.TryParse(d.GetString(), out var ds) ? (int)ds.TotalMinutes : 0;
                var (min, max) = niveis.GetValueOrDefault(p.MiniJogo, (0, 0));
                horas.Sort();
                lista.Add(new Evento(p.Tipo, dur, min, max, horas));
            }
        }

        lista.Sort((a, b) => a.Tipo.CompareTo(b.Tipo));
        _cache = (DateTime.UtcNow, lista);
        return lista;
    }
}
