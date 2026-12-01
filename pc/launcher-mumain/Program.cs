// Launcher do cliente MuMain no servidor do MU Estudo (o mesmo do cliente Godot).
// 1. Baixa do mu-estudo so o que mudou no cliente (versao.json com sha256 de cada arquivo).
// 2. Abre um tunel neste PC: cada porta do servidor vira 127.0.0.1:<porta> (e 127.127.127.127:<porta>,
//    o endereco que o OpenMU manda pro cliente) e segue por wss://<site>/ws/<porta> com a chave.
//    Nada escuta fora deste PC, e o servidor nao tem porta aberta.
// 3. Abre o Main.exe apontado pro connect server e fecha o tunel quando o jogo fecha.
// 0. Antes de tudo se atualiza: se o versao.json traz um launcher com outro sha256, baixa, troca o proprio exe
//    (o Windows deixa renomear o exe aberto: o atual vira .velho) e reabre o novo com os mesmos argumentos.
// Testes (Linux): MU_LAUNCHER_PASTA=<pasta>, MU_LAUNCHER_NAO_ABRIR=1 (so baixa),
// MU_TUNEL_UNIX=<pasta> (o tunel escuta em <pasta>/<porta>, socket Unix, em vez de TCP),
// MU_LAUNCHER_MANIFESTO=<nome.json> (outro manifesto na mesma pasta do site, pro teste da troca do launcher).
using System.Diagnostics;
using System.IO.Compression;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.Json;
using System.Text.Json.Serialization;

const string Site = "mu-estudo.integraction.com.br";
const string Base = $"https://{Site}/jogo/baixar/mumain";

var chave = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("chave.txt")!).ReadToEnd().Trim();
var pasta = Environment.GetEnvironmentVariable("MU_LAUNCHER_PASTA") is { Length: > 0 } p
    ? p : Path.Combine(AppContext.BaseDirectory, "cliente");
Directory.CreateDirectory(pasta);

// porta deste PC -> porta no servidor (ex.: o MuMain fixa o chat em 55980; o MU Estudo escuta em 45980)
var remotas = new Dictionary<string, int>();
var http = new HttpClient { Timeout = TimeSpan.FromMinutes(30) };
http.DefaultRequestHeaders.Add("X-Mu-Chave", chave);
http.DefaultRequestHeaders.CacheControl = new() { NoCache = true };

Console.Title = "Mu TD"; // o nome do servidor (27/11)
Console.WriteLine("Mu TD");
Console.WriteLine();

ApagarVelho();

try
{
    var manifesto = await BaixarManifesto();
    if (await AtualizarLauncher(manifesto))
    {
        return 0;
    }

    await Atualizar(manifesto);
    if (Environment.GetEnvironmentVariable("MU_LAUNCHER_NAO_ABRIR") == "1")
    {
        Console.WriteLine("MU_LAUNCHER_NAO_ABRIR: so atualizei.");
        return 0;
    }

    remotas = manifesto.Remotas ?? new();
    using var parar = new CancellationTokenSource();
    var tuneis = manifesto.Portas.Select(porta => Tunel(porta, parar.Token)).ToList();
    await Task.Delay(300);
    if (tuneis.FirstOrDefault(t => t.IsFaulted) is { } caiu)
    {
        throw caiu.Exception!.InnerException!;
    }
    if (Environment.GetEnvironmentVariable("MU_TUNEL_UNIX") is { Length: > 0 })
    {
        Console.WriteLine("Tunel de teste ligado. Ctrl+C pra sair.");
        await Task.WhenAll(tuneis);
        return 0;
    }

    var exe = Path.Combine(pasta, "Main.exe");
    Console.WriteLine();
    Console.WriteLine($"Abrindo o Mu TD {manifesto.Versao}");
    Console.WriteLine("  Conta: a mesma do site do Mu TD (mesmos personagens e itens)");
    Console.WriteLine("  Deixe esta janela aberta enquanto joga: ela e a conexao com o servidor.");
    using var jogo = Process.Start(new ProcessStartInfo(exe, ["connect", "/u127.0.0.1", $"/p{manifesto.Connect}"])
    {
        WorkingDirectory = pasta,
        UseShellExecute = false,
    })!;
    await jogo.WaitForExitAsync();
    parar.Cancel();
    return 0;
}
catch (Exception ex)
{
    Console.ForegroundColor = ConsoleColor.Red;
    Console.WriteLine();
    Console.WriteLine("Deu erro: " + ex.Message);
    Console.ResetColor();
    Console.WriteLine("Enter pra fechar.");
    Console.ReadLine();
    return 1;
}

async Task<Manifesto> BaixarManifesto()
{
    Console.WriteLine("Conferindo a versao no servidor...");
    var nome = Environment.GetEnvironmentVariable("MU_LAUNCHER_MANIFESTO") is { Length: > 0 } n ? n : "versao.json";
    var json = await http.GetStringAsync($"{Base}/{nome}?t={DateTimeOffset.UtcNow.ToUnixTimeSeconds()}");
    return JsonSerializer.Deserialize(json, Json.Default.Manifesto)!;
}

// o exe aberto agora (null quando roda pelo dotnet, sem exe proprio)
string? ExeAtual()
{
    var exe = Environment.ProcessPath;
    return exe is not null && !Path.GetFileNameWithoutExtension(exe).Equals("dotnet", StringComparison.OrdinalIgnoreCase) ? exe : null;
}

// o .velho da ultima troca: o exe antigo pode demorar um instante pra fechar
void ApagarVelho()
{
    if (ExeAtual() is not { } exe || !File.Exists(exe + ".velho"))
    {
        return;
    }

    for (var i = 0; i < 10; i++)
    {
        try
        {
            File.Delete(exe + ".velho");
            return;
        }
        catch (Exception) when (i < 9)
        {
            Thread.Sleep(300);
        }
        catch (Exception)
        {
        }
    }
}

// true: o launcher novo ja foi aberto e este fecha
async Task<bool> AtualizarLauncher(Manifesto m)
{
    if (m.Launcher is not { } novo || ExeAtual() is not { } exe)
    {
        return false;
    }

    string sha;
    await using (var f = File.OpenRead(exe))
    {
        sha = Convert.ToHexStringLower(await SHA256.HashDataAsync(f));
    }

    // a troca ja foi feita nesta abertura e o sha ainda nao bate: segue com este, sem dar volta
    if (sha == novo.Sha256 || Environment.GetEnvironmentVariable("MU_LAUNCHER_TROCADO") == "1")
    {
        return false;
    }

    Console.WriteLine($"Launcher novo ({novo.Baixar / 1048576.0:0.0} MB), atualizando...");
    var parte = exe + ".novo";
    try
    {
        var url = $"{Base}/arquivos/{novo.Sha256}{(novo.Gz ? ".gz" : "")}";
        await using (var corpo = await http.GetStreamAsync(url))
        await using (var origem = novo.Gz ? new GZipStream(corpo, CompressionMode.Decompress) : corpo)
        await using (var destino = File.Create(parte))
        {
            await origem.CopyToAsync(destino);
        }

        await using (var f = File.OpenRead(parte))
        {
            if (Convert.ToHexStringLower(await SHA256.HashDataAsync(f)) != novo.Sha256)
            {
                throw new InvalidDataException("o launcher veio diferente do publicado (sha256)");
            }
        }

        if (!OperatingSystem.IsWindows())
        {
            File.SetUnixFileMode(parte, File.GetUnixFileMode(exe));
        }

        File.Move(exe, exe + ".velho", true);
        File.Move(parte, exe);
    }
    catch (Exception ex)
    {
        // sem permissao na pasta (ex.: Arquivos de Programas) ou sem rede: segue com o launcher de agora
        Console.WriteLine($"  Nao deu pra trocar o launcher ({ex.Message}). Segue com este.");
        if (!File.Exists(exe) && File.Exists(exe + ".velho"))
        {
            File.Move(exe + ".velho", exe);
        }

        try
        {
            File.Delete(parte);
        }
        catch (Exception)
        {
        }

        return false;
    }

    var inicio = new ProcessStartInfo(exe) { UseShellExecute = false, WorkingDirectory = Environment.CurrentDirectory };
    foreach (var arg in Environment.GetCommandLineArgs().Skip(1))
    {
        inicio.ArgumentList.Add(arg);
    }

    inicio.Environment["MU_LAUNCHER_TROCADO"] = "1";
    Console.WriteLine("  Pronto. Abrindo o launcher novo...");
    Process.Start(inicio);
    return true;
}

async Task Atualizar(Manifesto m)
{

    // o que ja esta instalado: instalado.json guarda o sha256 de cada arquivo baixado
    var instaladoPath = Path.Combine(pasta, "instalado.json");
    var instalado = File.Exists(instaladoPath)
        ? JsonSerializer.Deserialize(File.ReadAllText(instaladoPath), Json.Default.DictionaryStringString) ?? new()
        : new Dictionary<string, string>();

    var faltam = m.Arquivos.Where(a =>
    {
        var local = Path.Combine(pasta, a.Nome);
        return !instalado.TryGetValue(a.Nome, out var sha) || sha != a.Sha256
            || !File.Exists(local) || new FileInfo(local).Length != a.Tam;
    }).ToList();

    long total = faltam.Sum(a => a.Baixar), feito = 0;
    if (faltam.Count > 0)
    {
        Console.WriteLine($"Baixando {faltam.Count} arquivos ({total / 1048576.0:0} MB)...");
    }

    var trava = new object();
    var ultimo = Stopwatch.StartNew();
    await Parallel.ForEachAsync(faltam, new ParallelOptions { MaxDegreeOfParallelism = 6 }, async (a, ct) =>
    {
        var local = Path.Combine(pasta, a.Nome);
        Directory.CreateDirectory(Path.GetDirectoryName(local)!);
        var parte = local + ".parte";
        for (var tentativa = 1; ; tentativa++)
        {
            try
            {
                var url = $"{Base}/arquivos/{a.Sha256}{(a.Gz ? ".gz" : "")}";
                await using (var corpo = await http.GetStreamAsync(url, ct))
                await using (var origem = a.Gz ? new GZipStream(corpo, CompressionMode.Decompress) : corpo)
                await using (var destino = File.Create(parte))
                {
                    await origem.CopyToAsync(destino, ct);
                }

                string sha;
                await using (var f = File.OpenRead(parte))
                {
                    sha = Convert.ToHexStringLower(await SHA256.HashDataAsync(f, ct));
                }

                if (sha != a.Sha256)
                {
                    throw new InvalidDataException($"{a.Nome} veio diferente do publicado (sha256)");
                }

                File.Move(parte, local, true);
                break;
            }
            catch when (tentativa < 3 && !ct.IsCancellationRequested)
            {
                await Task.Delay(2000, ct);
            }
        }

        lock (trava)
        {
            instalado[a.Nome] = a.Sha256;
            feito += a.Baixar;
            if (ultimo.ElapsedMilliseconds > 1000)
            {
                ultimo.Restart();
                Console.Write($"\r  {feito * 100 / Math.Max(total, 1),3}%  {feito / 1048576.0:0} de {total / 1048576.0:0} MB   ");
                File.WriteAllText(instaladoPath, JsonSerializer.Serialize(instalado, Json.Default.DictionaryStringString));
            }
        }
    });

    // arquivos que sairam da versao nova
    var nomes = m.Arquivos.Select(a => a.Nome).ToHashSet();
    foreach (var velho in instalado.Keys.Where(n => !nomes.Contains(n)).ToList())
    {
        File.Delete(Path.Combine(pasta, velho));
        instalado.Remove(velho);
    }

    File.WriteAllText(instaladoPath, JsonSerializer.Serialize(instalado, Json.Default.DictionaryStringString));
    if (faltam.Count > 0)
    {
        Console.WriteLine($"\r  100%  pronto.                         ");
    }

    Console.WriteLine($"Cliente em dia: {m.Versao}");
}

async Task Tunel(int porta, CancellationToken ct)
{
    var listeners = new List<Socket>();
    if (Environment.GetEnvironmentVariable("MU_TUNEL_UNIX") is { Length: > 0 } dir)
    {
        var caminho = Path.Combine(dir, porta.ToString());
        File.Delete(caminho);
        var s = new Socket(AddressFamily.Unix, SocketType.Stream, ProtocolType.Unspecified);
        s.Bind(new UnixDomainSocketEndPoint(caminho));
        listeners.Add(s);
    }
    else
    {
        foreach (var ip in new[] { IPAddress.Loopback, IPAddress.Parse("127.127.127.127") })
        {
            var s = new Socket(AddressFamily.InterNetwork, SocketType.Stream, ProtocolType.Tcp);
            try
            {
                s.Bind(new IPEndPoint(ip, porta));
                listeners.Add(s);
            }
            catch (SocketException ex)
            {
                s.Dispose();
                if (ip.Equals(IPAddress.Loopback))
                {
                    throw new Exception($"a porta {porta} ja esta em uso neste PC (outro OpenMU ou outro launcher aberto?): {ex.Message}");
                }
            }
        }
    }

    ct.Register(() => listeners.ForEach(l => l.Dispose()));
    await Task.WhenAll(listeners.Select(async l =>
    {
        l.Listen(16);
        while (!ct.IsCancellationRequested)
        {
            Socket cliente;
            try
            {
                cliente = await l.AcceptAsync(ct);
            }
            catch
            {
                return;
            }

            _ = Ligar(cliente, remotas.GetValueOrDefault(porta.ToString(), porta), ct);
        }
    }));
}

async Task Ligar(Socket cliente, int porta, CancellationToken ct)
{
    using var _ = cliente;
    using var ws = new ClientWebSocket();
    ws.Options.SetRequestHeader("X-Mu-Chave", chave);
    ws.Options.SetRequestHeader("Origin", $"https://{Site}");
    ws.Options.KeepAliveInterval = TimeSpan.FromSeconds(20);
    try
    {
        await ws.ConnectAsync(new Uri($"wss://{Site}/ws/{porta}"), ct);
    }
    catch (Exception ex)
    {
        Console.WriteLine($"  nao consegui ligar a porta {porta} no servidor: {ex.Message}");
        return;
    }

    using var fim = CancellationTokenSource.CreateLinkedTokenSource(ct);
    var subida = Task.Run(async () =>
    {
        var buf = new byte[65536];
        try
        {
            int n;
            while ((n = await cliente.ReceiveAsync(buf, SocketFlags.None, fim.Token)) > 0)
            {
                await ws.SendAsync(buf.AsMemory(0, n), WebSocketMessageType.Binary, true, fim.Token);
            }
        }
        catch
        {
        }
    });
    var descida = Task.Run(async () =>
    {
        var buf = new byte[65536];
        try
        {
            while (true)
            {
                var r = await ws.ReceiveAsync(buf.AsMemory(), fim.Token);
                if (r.MessageType == WebSocketMessageType.Close)
                {
                    break;
                }

                await cliente.SendAsync(buf.AsMemory(0, r.Count), SocketFlags.None, fim.Token);
            }
        }
        catch
        {
        }
    });
    await Task.WhenAny(subida, descida);
    fim.Cancel();
    try
    {
        cliente.Shutdown(SocketShutdown.Both);
    }
    catch
    {
    }

    if (ws.State == WebSocketState.Open)
    {
        try
        {
            await ws.CloseOutputAsync(WebSocketCloseStatus.NormalClosure, null, CancellationToken.None);
        }
        catch
        {
        }
    }
}

record Arquivo(string Nome, long Tam, string Sha256, bool Gz, long TamGz)
{
    public long Baixar => this.Gz ? this.TamGz : this.Tam;
}

// Launcher: o exe do launcher publicado (Nome = o nome dele), pra ele se trocar sozinho
record Manifesto(string Versao, int Connect, int[] Portas, Arquivo[] Arquivos, Dictionary<string, int>? Remotas = null, Arquivo? Launcher = null);

[JsonSourceGenerationOptions(PropertyNameCaseInsensitive = true)]
[JsonSerializable(typeof(Manifesto))]
[JsonSerializable(typeof(Dictionary<string, string>))]
partial class Json : JsonSerializerContext
{
}
