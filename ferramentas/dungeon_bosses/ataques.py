"""Dungeon das 3 etapas (24/11, o Murilo: "Alguns Bosses estao sem armas e com ataques genericos, como o arqueiro,
melhore essas animacoes e coloque uma arma na mao deles, algo que ja tenha no jogo").
Passo 1: o ataque de cada humanoide sai da biblioteca de animacoes do Meshy (no rig da rodada 3, 3d3/tarefas.json) no
lugar do Attack generico (acao 4): 3d3/<id>_atacar2.glb. 3 creditos cada. Passo 2: armas.py.
Uso: python3 ataques.py [ids...]"""
import os, sys
os.environ.setdefault('MESHY_SAIDA', '3d3')
import meshy_3d as m

# id -> acao do Meshy (docs.meshy.ai/en/api/animation-library)
ATAQUE = {
    's1a': 128,   # Ciclope Carniceiro: Heavy_Hammer_Swing (Great Hammer)
    's1b': 130,   # Senhor dos Fantasmas: mage_spell_cast (maos nuas, correntes)
    'b2b': 224,   # Lorde Arqueiro de Osso: Archery_Shot
    's3a': 125,   # Arconte Lich do Trovao: Charged_Spell_Cast (Thunder Staff)
    's3b': 237,   # Behemoth Touro Venenoso: Charged_Axe_Chop
    's3c': 242,   # Comandante Cavaleiro Sombrio: Charged_Slash
    'b3b': 129,   # Rainha Gorgona do Abismo: mage_spell_cast (Gorgon Staff)
}

if __name__ == '__main__':
    for i in sys.argv[1:] or ATAQUE:
        try:
            a = m.etapa(f'{i}_anim_atacar2_{ATAQUE[i]}', 'animations', {'rig_task_id': m.est[f'{i}_rig'], 'action_id': ATAQUE[i]})
            m.baixar(a['result']['animation_glb_url'], f'{i}_atacar2.glb')
        except Exception as e:
            print('ERRO', i, e, flush=True)
