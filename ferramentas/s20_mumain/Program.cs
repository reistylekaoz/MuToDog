// Mapas do S20 no formato do MuMain (rodada 19 do PLANO_MUMAIN): Deep Dungeon (World121) no lugar do Dungeon (World2)
// e Crimson Icarus (World133) no lugar do Icarus (World11). Converte os modelos (BMD 15 -> 10), o .att, o .map e o
// .obj (versão 0, com os tipos renumerados pra fugir dos que o MuMain trata à parte no Dungeon). Texturas, luz e
// altura ficam com o mumain_dream.py.
// Uso: dotnet run -- <s20/Data> <saida/Data>
using Client.Data;
using Client.Data.OBJS;

var origem = args[0];
var saida = args[1];
// tipos do Dungeon com código próprio no MuMain (ZzzObject.cpp: escondidos, armadilhas, cadeira)
int[] especiaisDungeon = { 6, 22, 39, 40, 51, 52, 59, 60, 145, 146 };
await Converter(121, 2, especiaisDungeon, (120, 227, 4));
await Converter(133, 11, Array.Empty<int>(), null);

async Task Converter(int de, int para, int[] evitar, (int y, int x, byte v)? casaFixa)
{
    var pastaMundo = Path.Combine(origem, $"World{de}");
    var pastaObjeto = Path.Combine(origem, $"Object{de}");
    var mundo = Path.Combine(saida, $"World{para}");
    var objeto = Path.Combine(saida, $"Object{para}");
    Directory.CreateDirectory(mundo);
    Directory.CreateDirectory(objeto);

    // .obj: os tipos usados ganham número novo, em ordem, pulando os especiais
    var obj = await new OBJReader().Load(Path.Combine(pastaMundo, $"EncTerrain{de}.obj"));
    var usados = obj.Objects.Select(o => (int)o.Type).Distinct().OrderBy(t => t).ToList();
    var novo = new Dictionary<int, int>();
    int proximo = 0;
    foreach (var t in usados)
    {
        while (evitar.Contains(proximo)) proximo++;
        novo[t] = proximo++;
    }
    if (proximo > 160) throw new Exception($"World{de}: {proximo} tipos, o MuMain carrega 160");

    // tipo sem modelo no S20 (marcador de luz ou som) sai do .obj: no número dele o MuMain acharia um modelo antigo
    int modelos = 0;
    foreach (var (t, n) in novo)
    {
        var arq = Path.Combine(pastaObjeto, $"Object{t + 1:D2}.bmd");
        if (!File.Exists(arq)) { novo[t] = -1; continue; }
        File.WriteAllBytes(Path.Combine(objeto, $"Object{n + 1:D2}.bmd"), Bmd10(File.ReadAllBytes(arq)));
        modelos++;
    }

    using (var ms = new MemoryStream())
    using (var bw = new BinaryWriter(ms))
    {
        bw.Write((byte)0);
        bw.Write((byte)para);
        var ficam = obj.Objects.Where(o => novo[o.Type] >= 0).ToArray();
        bw.Write((short)ficam.Length);
        foreach (var o in ficam)
        {
            bw.Write((short)novo[o.Type]);
            bw.Write(o.Position.X); bw.Write(o.Position.Y); bw.Write(o.Position.Z);
            bw.Write(o.Angle.X); bw.Write(o.Angle.Y); bw.Write(o.Angle.Z);
            bw.Write(o.Scale);
        }
        bw.Flush();
        File.WriteAllBytes(Path.Combine(mundo, $"EncTerrain{para}.obj"), Cifrar(ms.ToArray()));
    }

    // .att: tira o cabeçalho do S20, volta a 1 byte por casa (versão 0, 255 x 255) e cifra como o S6
    var att = Modulus(Path.Combine(pastaMundo, $"EncTerrain{de}.att"));
    Bux(att);
    var att6 = new byte[4 + 65536];
    att6[0] = 0; att6[1] = (byte)para; att6[2] = 255; att6[3] = 255;
    bool largo = att.Length >= 4 + 65536 * 2;
    for (int i = 0; i < 65536; i++)
        att6[4 + i] = largo ? att[4 + i * 2] : att[4 + i];
    if (casaFixa is { } c)
    {
        Console.WriteLine($"  casa ({c.x},{c.y}) era {att6[4 + c.y * 256 + c.x]}, fica {c.v}");
        att6[4 + c.y * 256 + c.x] = c.v;
    }
    Bux(att6);
    File.WriteAllBytes(Path.Combine(mundo, $"EncTerrain{para}.att"), Cifrar(att6));

    // .map: versão, número do mapa e as 3 camadas
    var map = Modulus(Path.Combine(pastaMundo, $"EncTerrain{de}.map"));
    map[1] = (byte)para;
    File.WriteAllBytes(Path.Combine(mundo, $"EncTerrain{para}.map"), Cifrar(map[..(2 + 65536 * 3)]));

    Console.WriteLine($"World{de} -> World{para}: {obj.Objects.Length} objetos (versão {obj.Version}), {usados.Count} tipos, " +
                      $"{modelos} modelos, att {att.Length} bytes, map {map.Length} bytes");
}

static byte[] Modulus(string arq)
{
    var b = File.ReadAllBytes(arq);
    return Client.Data.ModulusCryptor.ModulusCryptor.Decrypt(b[4..]);
}

static byte[] Bmd10(byte[] b)
{
    if (b[3] == 0x0A) return b;
    if (b[3] != 0x0F) throw new Exception($"BMD versão {b[3]}");
    int tam = BitConverter.ToInt32(b, 4);
    var dados = LEACrypto.Decrypt(b[8..(8 + tam)]);
    return new byte[] { (byte)'B', (byte)'M', (byte)'D', 0x0A }.Concat(dados).ToArray();
}

static void Bux(byte[] b)
{
    byte[] k = { 0xFC, 0xCF, 0xAB };
    for (int i = 0; i < b.Length; i++) b[i] ^= k[i % 3];
}

// o inverso do FileCryptor.Decrypt (o MapFileDecrypt do MuMain)
static byte[] Cifrar(byte[] claro)
{
    byte[] k = { 0xD1, 0x73, 0x52, 0xF6, 0xD2, 0x9A, 0xCB, 0x27, 0x3E, 0xAF, 0x59, 0x31, 0x37, 0xB3, 0xE7, 0xA2 };
    var r = new byte[claro.Length];
    byte chave = 0x5E;
    for (int i = 0; i < claro.Length; i++)
    {
        r[i] = (byte)(((claro[i] + chave) & 0xFF) ^ k[i % 16]);
        chave = (byte)((r[i] + 0x3D) & 0xFF);
    }
    return r;
}
