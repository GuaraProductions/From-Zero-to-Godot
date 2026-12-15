# Cenas EN dos exercícios: Design TL;DR

**Goal:** o aluno em inglês abre qualquer exercício, vê a interface em inglês e roda o próprio script (issue #5).
**Direction:** gerar as cenas EN uma única vez a partir das PT, commitar o resultado e manter um verificador automático.
**Why this one:** cenas normais e independentes, com pouco esforço. Cenas herdadas perderam porque as conexões de sinais herdadas atrapalham na L3E4 e na L4E1.

## Scope
- In: 15 cenas novas; correção de `en/List1/Exercise1` (script PT, textos PT) e `en/List3/Exercise5` (textos PT); script errado em `pt-br/Lista2/Exercicio2.tscn`; verificador.
- Out: renomear nós, mudar a estrutura de pastas, alterar testes.

## How it works
- Cada `ExerciseN.tscn` é cópia da cena PT com UID próprio, script EN e textos em inglês.
- Nomes internos dos nós continuam em português: os scripts EN dependem deles (`%Entrada`, `%Resultado`).
- L3E2: exports `dog_audio`, `cat_audio`, `sheep_audio`.
- L3E4: sinal `mudar_nome` vira `change_name`.
- L4E1: sinal `add_button_pressed`, export `task_button_scene`, subcena EN que reutiliza o script `TarefaButton`.
- L4E2: versões EN das janelas, com `operation_completed` e `inventory`.
- `utilities/VerifyExerciseScenes.gd`: roda em modo headless e confere script, UIDs, nós, sinais e exports de todas as cenas.

## Risks & validation
- UID duplicado abre a cena errada: o verificador falha nesse caso.
- Cena abre mas falha ao clicar: o verificador confere os sinais; a Lista 4 é testada com as soluções.
- Layout PT e EN podem divergir depois: não coberto.

## Other ideas (parked)
- Cena única com `tr()`; gerador permanente; nomes de nós em inglês.
