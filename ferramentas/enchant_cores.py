#!/usr/bin/env python3
# Cores do brilho do +7 ao +15 por item, da tabela EnchantEffect.txt do S21 da Webzen
# (RenderingData\EnchantEffect.txt dentro do Lang.mpr do cliente). O Lang.mpr do RealMU_S21
# que temos esta num zip ZipCrypto (XOR 20 13 77 por fora), sem a senha e sem bkcrack aqui,
# entao nao da pra abrir daqui; a mesma tabela S21 (item por item, com a cor por malha) esta
# transcrita em ../mu-ref/.../Renewal/EnchantEffect.xml, que o cabecalho declara ser o txt
# S21 1:1 (RGB 0..255, Mesh=-1 = uma cor pro item inteiro, senao uma linha por malha, a 1a e a
# cor do item; 0 0 0 = aquela malha nao brilha). Daqui a gente gera o NOSSO arquivo
# godot/dados/brilho/enchant.json; nao se copia o arquivo deles pro projeto.
#
# Secao -> grupo do item (0..14). O cliente le as secoes 0..15 e pula o resto (as 20/21 sao
# so-S21). Saida: "grupo,numero" -> [r,g,b] (0..1) quando e uma cor so, ou [[r,g,b]|null, ...]
# por malha (null = sem brilho naquela malha).
import json, os, re, sys
import xml.etree.ElementTree as ET

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# fonte autentica S21 (so leitura); de onde sai a tabela
FONTE = os.path.join(RAIZ, '..', 'mu-ref', 'dpk', 'local', 'Data', 'Local', 'Renewal', 'EnchantEffect.xml')
DESTINO = os.path.join(RAIZ, 'godot', 'dados', 'brilho', 'enchant.json')


def cor(r, g, b):
    if r == 0 and g == 0 and b == 0:
        return None
    return [round(r / 255.0, 4), round(g / 255.0, 4), round(b / 255.0, 4)]


def main():
    fonte = sys.argv[1] if len(sys.argv) > 1 else FONTE
    raiz = ET.parse(fonte).getroot()
    saida = {}
    itens = 0
    malhas = 0
    for sec in raiz.findall('Section'):
        idx = int(sec.get('Index'))
        if idx > 15:   # 20/21 so-S21, o cliente pula
            continue
        grupo = idx
        porcolor = {}   # numero -> {malha: cor}
        for it in sec.findall('Item'):
            num = int(it.get('Index'))
            m = int(it.get('Mesh'))
            c = cor(int(it.get('Red')), int(it.get('Green')), int(it.get('Blue')))
            porcolor.setdefault(num, {})[m] = c
        for num, ms in porcolor.items():
            chave = '%d,%d' % (grupo, num)
            if list(ms.keys()) == [-1]:
                v = ms[-1]
                if v is None:   # item inteiro sem brilho: nao entra
                    continue
                saida[chave] = v
                itens += 1
            else:
                maxm = max(k for k in ms if k >= 0)
                lista = [ms.get(i) for i in range(maxm + 1)]
                saida[chave] = lista
                itens += 1
                malhas += len(lista)
    os.makedirs(os.path.dirname(DESTINO), exist_ok=True)
    json.dump(saida, open(DESTINO, 'w'), separators=(',', ':'), ensure_ascii=False)
    print('%d itens (%d linhas por malha) em %s' % (itens, malhas, DESTINO))
    print('tamanho:', os.path.getsize(DESTINO), 'bytes')


if __name__ == '__main__':
    main()
