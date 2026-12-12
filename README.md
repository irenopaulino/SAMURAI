# RONIN / VIDEO COMBAT LAB

Protótipo independente em Godot 4.4+, extraído da leitura visual de 261118.mp4 (17,994 s). Placeholder stickman azul, inimigos pretos, fundo coral, rastros verdes e flashes amarelos. Não usa o vídeo como cutscene, não depende de assets externos e não altera o RONIN FURY existente.

## Executar

1. Descompacte o ZIP.
2. Abra o Godot 4.4.1 ou superior, importe o arquivo `project.godot`.
3. Pressione F6 na main.tscn ou F5 no projeto.
4. Para Android: instale os export templates correspondentes e configure o SDK Android e Java nas configurações do editor. Adicione um preset Android, exporte APK de debug e instale no celular. Para Web, adicione um preset Web com threads desativadas. O renderizador GL Compatibility foi selecionado para compatibilidade. Nenhum APK, binário ou build Web está incluído.

## Comandos (desktop / toque)

| Ação | PC | Mobile |
|---|---|---|
| Correr | A/D ou setas | Analógico horizontal |
| Corte, estocada e corte de cima em cadeia | J repetido | CORTE repetido |
| Golpe para trás sem virar previamente | Direção contrária + J | Analógico oposto + CORTE |
| Chute / joelhada | K | CORPO |
| Corte vertical | L | FORTE |
| Corte ascendente | W + L | Analógico para cima + FORTE |
| Corte reverso | S + L | Analógico para baixo + FORTE |
| Dash cortante | Shift | DASH |
| Rolamento | S + Shift | Analógico para baixo + DASH |
| Salto acrobático | Espaço | PULO |
| Corte aéreo | Espaço, J | PULO, CORTE |
| Chute aéreo | Espaço, K | PULO, CORPO |
| Corte descendente | Espaço, L | PULO, FORTE |
| Defesa/contra-ataque | I no momento do golpe, I novamente | DEFESA, DEFESA |
| Lançar espada verticalmente ou para frente | U (neutro ou direção) | ESPADA (neutro ou direção) |
| Recuperar espada próxima | U ou contato próximo | ESPADA ou contato próximo |
| Soco e cotovelada desarmados | J | CORTE |
| Agarrar/arremessar | O | AGARRAR |
| Finalização | F | FINAL |
| Reiniciar | R | REINICIAR |
| Modo de treino (inimigos sem ataque) | Tab | TREINO |

O analógico pode ser mantido com um dedo enquanto outro aciona golpes. O jogo é horizontal. A espada pode ser perdida temporariamente; a recuperação exige proximidade, não teleporte à distância. Os comandos têm buffer e podem cancelar a recuperação de outro ataque depois da janela ativa. A arena contém 15 oponentes comuns e um espadachim final; o posicionamento exato e o ritmo dependem do jogador.

## Rastreabilidade visual

A análise amostrou 90 instantes espaçados de 0,2 s do vídeo, mais uma visão geral de 36 instantes. Os tempos abaixo são aproximados e não são uma captura de movimento automática.

| Vídeo | Movimento observado / tradução jogável |
|---|---|
| 0,0–2,2 | Espada baixa; golpe curto em inimigo atrás; chute, corte vertical e recuperação baixa. CORTE reverso, CORPO, FORTE. |
| 2,2–3,8 | Aproximação, contato corporal, estocadas em sentidos opostos, giro e corte amplo. AGARRAR, CORTE, FORTE. |
| 3,8–5,2 | Espada sai da mão, golpes desarmados e chute de afastamento. ESPADA, CORTE, CORPO. |
| 5,2–7,2 | Troca de socos, joelhadas, chute alto, agarrão e rolamento/recuperação. CORTE, CORPO, AGARRAR, DASH para baixo. |
| 7,2–9,0 | Salto/giro, golpes em sequência, retomada da lâmina, cortes aéreos e aterrissagem. PULO, ESPADA, CORTE/FORTE. |
| 9,0–11,8 | Duelo com adversário armado, antecipação, esquiva, defesa, resposta veloz e corte descendente. DEFESA, DASH, CORTE/FORTE. |
| 12,0–13,2 | Lançamento vertical da espada e recuperação. ESPADA neutro, ESPADA próxima. |
| 13,2–15,8 | Corrida baixa, dash ofensivo, lançamento do adversário, ataques no ar, corte descendente e repetição de avanços. DASH, FORTE para cima, PULO, CORTE. |
| 15,8–17,99 | Contato próximo, estocada/finalização, flash contrastante, recuperação final. AGARRAR, CORTE, FINAL. |

## Implementação

- `moves.gd`: 24 poses vetoriais e 23 definições de movimento, incluindo duas de inimigos. As janelas de ação são parametrizadas em segundos.
- `fighter.gd`: CharacterBody2D, gravidade, colisão do piso, buffer, cancelamento, articulações interpoladas, movimento do corpo junto aos golpes.
- `game.gd`: detecção de contato com o segmento visível da arma e amostras das articulações do alvo; varredura entre amostras temporais; IA, ondas, Camera2D, hitstop, partículas, afterimages, espada lançada com gravidade e captura próxima.
- `corpse.gd`: RigidBody2D para corpos derrotados (um corpo rígido por personagem, não ragdoll articulado).
- `hud.gd`: HUD e controle multitouch.
- `assets`: seis sons de placeholder sintetizados originalmente, não extraídos do vídeo.

## Limites e validação

O executável do Godot e templates de exportação não estavam disponíveis no ambiente de criação; o acesso de rede do container também não permitiu obtê-los. O código, dados e referências de arquivo foram revisados estaticamente. Ainda é necessário importar no editor, verificar parser e erros de execução, testar cada comando no desktop, medir contato/latência e testar multitoque e ergonomia no Android. Não se trata de uma reprodução frame a frame comprovada: poses, velocidade, IA, força e tempo foram reconstruídos manualmente e precisam ser calibrados com a execução lado a lado do vídeo. Não foi exportado APK ou Web. Não há commit ou branch de GitHub associado a este protótipo independente.
