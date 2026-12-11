# Base3D — projeto de jogo de ilhas

Base3D é o nome técnico interno. O nome comercial do jogo ainda não foi definido.

## Base existente

O desenvolvimento começa diretamente dos projetos oficiais, sem incorporar código da Base3D antiga. Luanti 5.18.1 (C++) e VoxeLibre 0.92.4 (Lua). A Base3D antiga permanece preservada e não é dependência.

## Primeira etapa: cliente Windows

Referência visual aprovada em 10/12/2026: cenário de ilhas flutuantes em tela cheia, menu lateral escuro translúcido, destaque dourado, controles claros e poucos painéis.

- Jogar, Mundos, Multijogador, Configurações, Complementos, Créditos e Sair.
- Interface em português brasileiro, adaptável à resolução.
- A área de novidades deve exibir apenas informações reais da versão.
- Base3D é um rótulo provisório, não a marca definitiva.
- Integrar ao cliente real, preservando criação e carregamento de mundos, opções e licenças.
- Compilar e testar a versão Windows antes de adaptar e corrigir a versão Android.

## Direção do jogo

- Um único mundo vertical com ilhas flutuantes, incluindo a zona habitável e a zona cósmica.
- Depósitos minerais finitos e rochas com composição variável, em vez de blocos de minério puro.
- Máquinas para extração, separação, refinamento e automação; sem criação mágica de metais.
- Dragões domesticáveis para voo e transporte, substituindo os cavalos.
- NPCs inteligentes, economia com produção e consumo persistentes, inclusive fora das áreas carregadas.
- Substituir criaturas características do Minecraft por fauna original.
- Evolução gradual de texturas, modelos, sons e identidade visual.

Esses itens são direção de desenvolvimento, não uma declaração de funcionalidades já implementadas. Detalhes de balanceamento e espécies permanecem em aberto.

## Licenças

Preservar as licenças e os avisos de autoria do Luanti (LGPL-2.1 ou posterior), VoxeLibre (GPL-3.0 ou posterior) e de cada recurso incorporado. Disponibilizar os fontes correspondentes às versões distribuídas nos termos aplicáveis.

## Estado atual

Tela inicial simplificada, patch C++ de pausa e bloqueio de skins adicionados. Compilação e execução gráfica ainda precisam ser validadas. A arte final de fundo ainda não está incorporada.

## Preparar e jogar no Windows

Instale Git, Python 3 e use PowerShell 5.1 ou superior. Na raiz deste repositório:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/prepare-windows.ps1
```

O script usa o binário oficial Windows x64 do Luanti 5.18.1 e baixa o código do VoxeLibre 0.92.4 do Mesehub. Aplica a tela inicial e bloqueia a personalização de skin no jogo. O menu de pausa personalizado exige o executável compilado pelo workflow Windows; o modo local sem -EngineArchive usa o executável oficial. Execute `dist/windows/JOGAR.bat`. Para obter também os fontes do motor, use `-FetchEngineSource`. Não é uma compilação nova do C++.

O nome comercial continua indefinido. Os diretórios de distribuição e dependências baixadas não são versionados. Novos mundos criados pelo diálogo do projeto usam o núcleo de ilhas. Mundos antigos não são convertidos automaticamente.

## Cliente: regras de interface

A tela inicial abre sem cabeçalho de abas, com navegação lateral. As páginas de mundos, rede, complementos e créditos usam as funções nativas. O menu de pausa mantém os callbacks reais de continuar, configurações, volume, saída e senha multiplayer. A aparência padrão do personagem é fixa; não há seletor de skin nesta etapa. O bloqueio vale para mundos servidos pelo nosso jogo, não para servidores externos de terceiros. Para o fundo original, adicione client/menu/project_background.png sem elementos de UI; na ausência dele, o menu usa a arte disponível na base oficial.

## Núcleo de mundos — fase 1

Cinco modos: Sobrevivência, Ilha Solitária, Bloco Único, BioTec e Criativo. Hardcore é uma opção independente. Novos saves têm project_world.conf. O gerador inicial usa singlenode e ilhas separadas por uma grade de 480 blocos com deslocamento determinístico; valores provisórios. A ilha inicial fica em y=320. As regiões verticais são provisórias e ficam na faixa do Overworld durante a migração. BioTec já guarda a política de hostilidade e proibição de domesticação, mas a IA e o bloqueio de domesticação ainda não estão implementados. A mineração geológica, máquinas, NPCs, dragões, remoção de mobs herdados e progressão completa da ilha solitária/bloco único seguem pendentes. O Hardcore registra morte por jogador; dano em Criativo precisa de validação específica. Não é uma versão comercial pronta.

A execução anterior compilou o C++, mas falhou ao baixar VoxeLibre (HTTP 403). Se possuir o ZIP oficial 0.92.4, use `-GameArchive C:\caminho\voxelibre.zip` para preparar o pacote local sem trocar a versão. A validação de versão e o hash são registrados; a procedência do arquivo local precisa ser conferida pelo usuário.

## Geologia — fase 2

Jazidas tridimensionais finitas, determinísticas por seed e ilha, com perfis de composição distintos (ferro, cobre, ouro, níquel e matriz rochosa). O bloco usa param2 para guardar o perfil e a rocha extraída conserva-o nos metadados. Não há minério puro gerado pelo núcleo. O prospector manual é fabricado com dois pedregulhos e dois gravetos; clique esquerdo na rocha mineral para ver os teores. O minério extraído não se regenera. As funções de recuperação e rejeitos conservam massa, mas ainda não estão ligadas a uma máquina. Texturas e valores provisórios; minas antigas já geradas não são substituídas automaticamente. A geração de todas as ilhas continua distante; nenhum sistema de economia ou IA foi adicionado nesta etapa.

## Processamento mineral — fase 3

Separador primitivo (40%, 4 s por lote) e refinaria (85%, 3 s), alimentados por carvão ou carvão vegetal. Um lote consome uma rocha ou um rejeito e um combustível; a máquina preserva metais não recuperados em rejeitos com composição persistente. As saídas precisam ter espaço antes do consumo; inventário e temporizador ficam no bloco. Nove grânulos formam uma pelota, nove pelotas um lingote (81 unidades). Ferro, ouro e cobre utilizam os lingotes do VoxeLibre; níquel tem item próprio. Esses números, receitas e texturas são provisórios. Máquinas processam um lote por clique, não há rede elétrica nem automação fora da região carregada. Testes puros verificam conservação de massa e rejeitos; integração gráfica e comportamento real do inventário ainda precisam de validação. A correção do script PowerShell restaura a opção -GameArchive e inclui teste de sintaxe no CI. A disponibilidade do download oficial permanece uma limitação independente.

## Cadeia metalúrgica — fase 4

O fluxo obrigatório dos minerais do projeto é rocha bruta → triturador → separador (40%) ou separador avançado (85%) → concentrado → forno metalúrgico → metal líquido → fundição → lingote. Rejeitos continuam processáveis. O forno usa combustível e cadinhos refratários reutilizáveis; cada cadinho guarda até 81 unidades de um único metal. A fundição acumula sobras por metal e devolve o cadinho vazio; 81 unidades viram um lingote. O botão Retirar sobra permite recuperar uma reserva líquida em um cadinho vazio. Removidas as receitas do projeto que produziam lingotes diretamente com pelotas; pelotas antigas continuam aceitas pelo forno. Nenhuma tubulação, bomba, liga, temperatura física ou tanque conectado foi implementado ainda: o metal líquido é um inventário/estado persistente, não um fluido de terreno. Receitas, tempos, eficiência e texturas são provisórios. Máquinas antigas recebem os novos slots sem apagar inventários, e o timer anterior é interrompido na migração. Receitas e fontes alternativas de metais herdadas do VoxeLibre ainda precisam de auditoria. Corrigida a duplicação residual do script PowerShell; o download oficial pode continuar bloqueado. Validação no jogo ainda pendente.

## Automação e transporte — fase 5

Máquinas têm modo automático e forno/fundição podem operar em modo tubulação, com reservatórios de 324 unidades por metal. A bomba orientada transfere até 27 unidades a cada dois segundos através de tubulações refratárias conectadas (busca limitada a 128 posições, sem atravessar áreas descarregadas). Tanques guardam até 810 unidades de um único metal; também recebem e enchem cadinhos manualmente. Esteiras orientadas movem até oito itens sólidos por ciclo usando inventário interno, sem entidades físicas, e respeitam entradas de máquinas. Todas as conexões automáticas exigem o mesmo proprietário e proteção compatível. Máquinas antigas podem ser reivindicadas pelos botões de configuração; não alteram o conteúdo existente. Ative Automático e Tubulação no forno/fundição, oriente bomba com entrada para a fonte e saída para tubulação/tanque/fundição. As bombas e esteiras não exigem eletricidade nesta fase; sistema elétrico, visual animado de carga, filtros, mistura de ligas e temperatura são etapas posteriores. Não há simulação industrial fora da área carregada. Testes puros de capacidade e roteamento adicionados; validação no jogo ainda pendente. Valores e receitas provisórios.

## Mineradora automática — fase 6

A mineradora quebra pedras reais do cenário, em vez de regenerar minério. A face dourada aponta para a jazida; alcance inicial de oito blocos, um bloco a cada dois segundos, carvão mineral/vegetal com carga para oito blocos. Ela só quebra mcl_core:stone (produz pedregulho) e project_world:mineral_rock (preserva perfil mineral), sem atravessar obstáculos, áreas protegidas ou descarregadas. A extração para quando a saída está cheia; combustível não é consumido em tentativas bloqueadas. Coloque uma esteira atrás para o minério bruto, e outra em uma face lateral para o pedregulho; esteiras também podem alimentar o slot de combustível. Ative pelo botão Ligar. A máquina não se desloca, não força carregamento, não quebra Bloco Único e não distingue pedra natural de pedra comum colocada por jogadores em áreas desprotegidas. Números e receita provisórios; modelos/texturas e validação real do jogo pendentes. Testes de seleção, alcance e combustível incluídos.

## Robô trabalhador e combustível — fase 7

Robô colocado ao lado do alvo; representação humanoide em nodebox com mochila visível. Clique direito abre mochila de 18 espaços, ferramenta e óleo. Com o marcador, clique esquerdo no robô e depois no bloco adjacente escolhido. Ative Ligar: o robô só quebra aquele bloco, usando picareta para pedra/pedregulho/minério ou machado para tronco. A durabilidade usa os valores _mcl_diggroups do VoxeLibre e add_wear_by_uses, sem bônus de encantamentos nesta fase. Óleo de madeira: prepare um tronco e um graveto no crafting e processe a carga no forno nativo (consome combustível). Uma unidade de óleo rende oito ações; cada bloco extraído consome uma carga e desgasta a ferramenta; sem alvo, ferramenta, carga/óleo ou espaço, não há produção. A mochila e o alvo persistem no mundo. O robô ainda não anda nem descarrega automaticamente. A mineradora fixa continua separada. A fundição agora exige carvão inclusive no modo automático; bombas e esteiras exigem óleo temporariamente até existir eletricidade, consumido apenas quando transferem. Tanques passivos e coleta manual não consomem energia. Água e lava continuam com a reação nativa; novas ilhas iniciais recebem duas pequenas fontes separadas para permitir gerador de pedra comum. Não se geram metais no gerador. Saves já gerados não recebem fontes retroativamente, e o modo Bloco Único mantém sua mecânica específica de progressão ainda provisória. Validação in-game e balanceamento pendentes.

## Ilhas próximas e Bloco Único

Quatro ilhas iniciais adicionais em Sobrevivência, BioTec e Criativo, com cerca de 35–50 blocos de vazio entre as bordas da ilha principal e as vizinhas. O mundo distante mantém o espaçamento original; Ilha Solitária e Bloco Único continuam sem outras ilhas. Recomendado criar mundo novo para evitar regiões previamente geradas como ar. O menu agora usa cinco botões, Hardcore e semente opcional, sempre com singlenode. Bloco Único permanece no ponto inicial e entrega recursos básicos por coleta manual, com água e lava uma vez e 60 amostras minerais finitas durante a progressão inicial. Não é fonte ilimitada de metais. Balanceamento e execução gráfica pendentes.

## Derrubada de árvores

Ao cortar tronco com machado, o sistema procura a seção natural acima do corte e galhos ligados. Madeira colocada pelo jogador após esta atualização é marcada, áreas protegidas e árvores conectadas a outra base bloqueiam a derrubada automática. Caso haja dúvida, corta apenas o bloco escolhido. Árvores muito grandes ou de tronco múltiplo ainda usam corte manual. O tronco abaixo do corte permanece. Folhas não compartilhadas caem e geram drops nativos (mudas, gravetos e maçãs conforme a espécie). O robô usa a mesma seleção, pagando uma ação de óleo e um uso do machado por tronco, e só derruba se toda a produção couber na mochila. Madeira já colocada em saves antigos não tem marcação retroativa; a detecção é conservadora, não garante identificar todas as construções antigas. Animação física de tombamento ainda não implementada. Teste gráfico pendente.

## Controles do protótipo

E abre o inventário nativo, incluindo crafting e armadura no modo Sobrevivência. I substitui E na função auxiliar (Aux1); os controles de gamepad permanecem iguais. O empacotador ajusta as duas teclas sem alterar as demais configurações.

## Regiões verticais

Infernal: ilhas de netherrack, pedra negra, basalto, areia das almas, magma e glowstone, com bosques de fungos carmesim e distorcidos (hifas, copas de verrugas e shroomlight), raízes e uma lagoa de lava contida por ilha. Cósmica/Céu: ilhas de pedra do End e plantas de chorus ramificadas. A distribuição é determinística e recortada por chunk, mantendo as ilhas e jazidas finitas do projeto. Ambas as regiões permanecem no mesmo mundo contínuo; não são dimensões separadas. Os elementos usam IDs da versão VoxeLibre 0.92.4. Não inclui cidades do End, fortalezas, mobs regionais ou portais novos. Mundos já gerados não são substituídos; crie mundo novo para testar. Formas, densidade e comportamento das plantas ainda precisam de validação visual.

## Três regiões e esqueletos

Novos mundos têm apenas Inferno (Y≈36), Habitável (Y≈320, com ilhas nevadas ocasionais longe do início) e Céu (Y≈1060). A atmosfera usa a altitude, com transição a partir de Y=220 ao descer, névoa infernal de até 36 blocos e céu cósmico acima de Y=750. Limite biológico provisório do Inferno: Y≤120. Esqueletos normais de arco e espada de ferro reutilizam o modelo e a IA de VoxeLibre. Nascimento apenas no Inferno em mundos com várias ilhas; o gerador regional usa posições carregadas, chão sólido e limite local de seis esqueletos. Variantes nativas não nascem naturalmente. Dentro do Inferno, são imunes à lava e fogo ambientais; fora dele, queimam e perdem 1 HP/s mesmo na água, à noite ou sob teto, e a combustão cessa ao voltar. Névoa, iluminação, spawn, animação de espada e integração de dano exigem teste no jogo real. Mudanças de geração só em chunks novos; recomenda-se mundo novo.

## Tela de mundos

A aba local do menu foi substituída por uma interface dedicada de mundos salvos com modo, Hardcore, seleção, Jogar, Novo mundo, Voltar e Exclusão com confirmação nativa. Não há seleção de jogo, mods, modo criativo global, hospedagem ou opções de dano nesta tela. Os modos e Hardcore são definidos na criação e lidos do project_world.conf; mundos legados permanecem acessíveis. O menu inicial e a tela de mundos usam layout próprio, sem cabeçalho ou rodapé VoxeLibre. Validação gráfica pendente.

## Identidade dos menus

Tema comum do cliente em `client/menu/project_menu_theme.lua`: início, mundos e criação mantêm layouts dedicados; multijogador, complementos e créditos recebem cabeçalho e retorno ao início, preservando os controles internos nativos. Configurações e diálogos secundários recebem a paleta comum sem reescrever suas funções. Pausa C++ mantém o layout compacto existente. Inventário, crafting e interfaces dos mods durante a partida não são redesenhados nesta fase. Validação gráfica pendente.

## Geração de fragmentos v2

Criativo é uma opção independente em Sobrevivência, Ilha Solitária, Bloco Único e BioTec. Saves antigos mantêm a geometria anterior; mundos novos recebem generation_version=2. O mundo habitável tem fragmentos irregulares, árvores, vegetação, lagos, cavernas simples, rochas e jazidas finitas. A ilha inicial contém três árvores e duas lagoas ligadas por um canal com desnível para reação natural de água e lava, sem máquina geradora. Ilhas grandes são raras (alvo de 9% das ilhas habitáveis distantes); a maioria recebe quatro casas de vila ou ruínas. Marcadores geram uma população inicial de animais e, nas vilas, aldeões nativos, uma vez quando carregados perto de jogadores. BioTec não gera essa população até existir IA hostil apropriada. Não há cidades completas, economia persistente ou novas espécies nesta fase. O comportamento real dos líquidos, a população, a aparência e a integração gráfica precisam ser testados. Crie um mundo novo.

### Limite da agua

Nos mundos do projeto, agua corrente e fontes evaporam em Y <= 120 (mesmo limite do Inferno usado pelos esqueletos). O callback de transformacao de liquidos remove a agua nova, e um ABM limitado a altitude limpa fontes existentes e colocacoes por mods em blocos carregados. Lava e geradores acima do limite nao sao modificados. Nao existe barreira solida. Validacao no cliente pendente.

### Criativo e iluminação infernal

O modo criativo sincroniza o inventário nativo de VoxeLibre e concede as permissões de voo e movimento rápido do motor (K/J por padrão). Ao sair do criativo, revoga apenas permissões concedidas pelo projeto. A iluminação infernal mínima passa a 55% com névoa preservada; novos fragmentos recebem glowstone na superfície e shroomlight exposto nas árvores. As mudanças ambientais e de permissões valem para saves existentes, mas decoração de terreno só aparece em novos chunks. Teste gráfico e poderes reais no Windows pendentes.

## Bloco Único e primeiro dragão

O Bloco Único exibe o recurso da fase, mantém o bloco central e exige picareta para coletar pedra ou minério em sobrevivência; quebrar à mão avança a fase sem recompensa. Usa desgaste da ferramenta e preserva a reserva mineral finita. O Criativo mantém a exceção de coleta sem ferramentas. Pedra e minérios comuns já passam pela verificação nativa mcl_autogroup.can_harvest e mcl_item_entity; não foi alterada essa lógica.

O primeiro dragão é uma entidade voadora própria com malha temporária recolorida do VoxeLibre, 40 HP, ataque de mordida de 6 HP, neutro até ser atacado; BioTec detecta jogadores de sobrevivência a até 36 blocos e ataca. Não destrói terreno, não é chefe nem gera portais. Encontros naturais raros em áreas habitáveis carregadas, com um nascimento por célula de 160 blocos; Bloco Único sem nascimento natural. Ovo de teste no Criativo. Domesticação, montaria, modelo autoral e IA de fogo ainda não implementados; valores provisórios. Teste real de voo, colisão, combate e inventário necessário.

### Modelo original do dragão

Modelo B3D e textura PNG próprios, gerados por `node scripts/generate-dragon.cjs`. Corpo de 1,72 bloco, altura até chifres de 2,1 blocos desde as patas, cabeça de 0,47 bloco de largura, envergadura de aproximadamente 7,2 blocos, quatro patas e cauda articuladas. Animações de voo (1–25), repouso (26–27) e caminhada (28–48); tentativa periódica de pouso em terreno carregado e plano. Mantém comportamento neutro e hostilidade BioTec anteriores. Montaria e domesticação ainda não implementadas. A malha e animações precisam de validação gráfica no Luanti; caixas de colisão representam o corpo, não as asas.

## Geração v3: lagos naturais e cachoeiras

Mundos novos recebem generation_version=3. Mantém v2 e anteriores para não alterar terreno de saves existentes. Relevo habitável mais variado, bacias irregulares de 1–5 blocos de profundidade, margens de terra/areia, canais em declive que atingem a borda real do fragmento. Apenas bacias recebem fontes de água; o motor preenche canais e quedas pela simulação nativa. Ilha inicial preserva os três troncos, lago de água e lago de lava ligados ao canal do gerador, com saída de água para o vazio. Não cria água no Inferno; a evaporação anterior permanece. Testes geométricos não comprovam a reação dos líquidos no cliente. O modelo de dragão anterior não foi alterado nesta revisão; precisa de revisão artística separada.

## Geração V4 — cavernas naturais

Mundos novos usam generation_version=4: entradas de superfície, corredores de três blocos de largura com descida em degraus e câmaras subterrâneas de contorno irregular. A geração é determinística por ilha, evita bacias e canais, preserva três blocos de base e pelo menos dois de teto fora da entrada. Ilhas grandes podem ter até três sistemas separados; a presença depende do espaço real disponível. Desativa as cavidades antigas da V3 apenas nos novos mundos V4. Mundos V1–V3 mantêm a sua versão. Não altera o módulo local project_dragons. A iluminação natural e a exploração no cliente precisam de teste gráfico.

## Geração V5 — biomas habitáveis

Cinco biomas dominantes por ilha: pradaria, floresta, selva, taiga e deserto. Madeira, folhas, vegetação e solos nativos do VoxeLibre; densidade diferente por bioma. Lagos e canais permanecem e prevalecem sobre o clima (oásis no deserto, água sem congelamento automático na taiga). A ilha inicial mantém a geração de recursos e uma alternativa verificada de entrada de caverna no oeste. A ilha solitária menor não recebe caverna garantida. Mundos V1–V4 mantêm a geração anterior, inclusive a ausência possível de caverna inicial na V4. Novos mundos V5 são necessários para os biomas. Nenhum arquivo do módulo local dos três dragões é substituído. A renderização e a física real ainda precisam ser testadas no cliente.

## Fauna infernal e compatibilidade dos dragões

Lobo espiritual: malha de lobo nativa com efeito translúcido azulado e brilho. Encontro raro no Inferno; três ossos para domesticar (exceto BioTec), clique direito de mão vazia alterna seguir/ficar. Qualquer dano positivo dispersa o lobo; registro de retorno persistente por 30 segundos, reaparece perto do dono online em terreno seguro ou perto de sua origem quando selvagem. Se não houver local seguro carregado, aguarda. Não morre definitivamente. O esqueleto guerreiro usa agora a malha nativa de espada do wither com textura clara. Quando o módulo opcional project_dragons está presente, o antigo spawner de dragão é desativado e o módulo assume as três espécies. O módulo gráfico dos dragões continua distribuído no pacote local, não no repositório. Validação gráfica e teste real do retorno pendentes.

## Fauna V5 — populações naturais por bioma

Grupos suplementares de animais nativos, gerados sem modificar blocos em ilhas V5 novas ou existentes. Pradaria: vacas, cavalos e coelhos; floresta: porcos, lobos e coelhos; selva: galinhas, jaguatiricas e papagaios; taiga: coelhos, lobos e ovelhas; deserto: coelhos e lhamas. A ilha inicial recebe vacas e coelhos além dos animais já previstos. Cotas de dois a três por grupo, persistentes por ilha e incrementadas somente após spawn bem-sucedido. Limite de dois spawns por ciclo de oito segundos, distância de jogadores, chão natural e seguro, áreas protegidas e chunks carregados verificados. Não há reposição automática depois de atingida a cota; reprodução e comportamento são os nativos. Não habilita fauna passiva no BioTec nem no OneBlock. Não altera os dragões locais, o lobo espiritual ou a iluminação cósmica.

## Geração V6 — vegetação orgânica e quedas de água limitadas

Novos mundos V6 usam os mesmos biomas, lagos, cavernas e recursos da V5, com árvores procedurais de alturas variadas, galhos conectados, copas irregulares, raízes em declives, clareiras e densidades locais. Árvores usam blocos nativos, sem animações, entidades ou partículas adicionais. Madeira prevalece sobre folhas quando copas se sobrepõem; estruturas, canais e entradas de caverna são evitados. Mundos anteriores não têm sua vegetação reescrita. O corte automático de árvores mantém as regras conservadoras existentes (árvores grossas ou com raízes podem exigir corte manual).

Em todas as versões, quedas abertas com mais de 20 blocos consecutivos de água corrente recebem um fim técnico invisível, sem colisão e não inundável, removido quando o fluxo termina ou um pouso sólido aparece. Fontes e lagos não são alterados; fluxo junto a paredes, quedas que alcançam chão a até cinco blocos e chunks não carregados são preservados. Evaporação infernal anterior continua. A migração de quedas antigas opera apenas em blocos ativos. A regra limita quedas verticais abertas, não mede o comprimento total de rios ou a trajetória de fluxos que mudam de coluna. Desempenho e física nativa precisam de validação em jogo.

## Fauna hostil regional — primeira etapa

Três variantes com malhas e combate nativos VoxeLibre: aranha caçadora (24 HP, mordida 4 HP e veneno, cavernas escuras com teto rochoso), fera de magma (28 HP, 6 HP, resistente a fogo e lava, não se divide ao morrer), ácaro cósmico (18 HP, 3 HP, deslocamento rápido e coloração violeta). Valores base sujeitos à dificuldade nativa. Ovos criativos registrados. Geração suplementar em terreno natural carregado, longe de jogadores, com sustentação e espaço livre, excluindo áreas protegidas. Limites locais de 2/3/3 e oito monstros, até dois spawns por ciclo de 10 segundos. Sem geração no OneBlock; no Solitário só nas cavernas. BioTec recebe inimigos; não altera regras de domesticação anteriores. Sem alterações nos dragões, no lobo espiritual ou na geração V6. Modelos e IA são variantes nativas provisórias, não criaturas com malhas próprias; teste em jogo pendente.

## Preparação Windows — arquivo fixado

A etapa de empacotamento não depende mais da consulta Git ao Mesehub (que devolveu HTTP 403 no runner Windows). `scripts/fetch-voxelibre.ps1` tenta o ContentDB e um espelho alternativo, aceitando exclusivamente o SHA256 do arquivo VoxeLibre 0.92.4 já usado na distribuição. Caso as origens não funcionem, execute `./scripts/fetch-voxelibre.ps1 -LocalArchive caminho/do/arquivo.zip`, depois `./scripts/prepare-windows.ps1 -GameArchive .upstream/voxelibre-0.92.4.zip`. A revisão do motor e upstream.json permanecem inalterados, para manter compatibilidade com o atualizador instalado. O acesso às origens remotas e a execução gráfica ainda devem ser validados pelo workflow/Windows. Nenhuma criatura nova nesta revisão.

## Inferno — Fantasma lamentador

Criatura original com malha OBJ e textura próprias, translúcida e luminosa. Congela ao ser observada por qualquer jogador vivo dentro de 32 blocos, com cone frontal e linha de visão desobstruída. Persegue quando não é observada; atravessa paredes, mas não cruza a fronteira infernal, áreas protegidas ou blocos descarregados. Ataque de contato somente quando não observada e com linha de visão. Jogadores criativos não são atacados, mas podem congelar o fantasma. Limite local de dois, uma nova aparição por ciclo de 15 s. Valores provisórios: 24 HP, 4 HP de dano e velocidade 4,2 blocos/s. Sem geração natural no OneBlock/Solitário. A fera de magma do projeto deixa de surgir naturalmente, preservando registro para saves antigos; outros mobs nativos não foram removidos globalmente. A tribo das raposas espirituais ainda não foi implementada. Detecção usa a direção do olhar e posição dos olhos reportadas pelo servidor, não a imagem da câmera; visão em terceira pessoa e renderização precisam de teste no cliente.

## V7 — Aldeias das raposas espirituais

Novos mundos V7 mantêm a geração V6 e adicionam raras aldeias em ilhas infernais grandes. Quatro casas de pedra negra e madeira infernal em terraços sustentados, caminhos iluminados e quatro marcadores de moradores, sem invadir a depressão de lava. Cada marcador é consumido após o primeiro nascimento bem-sucedido. Raposa e humano são duas malhas originais provisórias da mesma entidade persistente: nome, vida e posição natal permanecem durante transformação. Em sobrevivência, assume forma humana ao se aproximar de um jogador visível (5 blocos) com espaço livre; volta a raposa ao se afastar (8 blocos) ou sofrer agressão. Moradores não domesticáveis, diálogo inicial por clique direito. No BioTec permanece raposa hostil; sem aldeias em OneBlock/Solitário. Malhas OBJ estáticas nesta fase, sem animações esqueléticas nem economia. V6 e anteriores preservam seu terreno; ovo criativo permite testar a criatura em chão infernal seguro. Testes de lógica não substituem execução gráfica.

## Criativo — catálogo de criaturas

Na aba nativa de criaturas (ícone de vaca), o botão **Criaturas do Base3D** abre um catálogo dividido em Habitável, Inferno e Cósmica. Com project_dragons instalado, são 20 ovos de invocação disponíveis; a versão sem esse módulo exibe apenas os existentes. Clique no ovo ou nome para receber um item; espaço no inventário e permissão criativa são verificados no servidor. Reutiliza IDs de ovos existentes, adiciona o ovo ausente do esqueleto guerreiro e diferencia ícones por cor. Os ovos selecionados são exclusivos do Criativo; removido o grupo nativo spawn_egg desses itens para evitar que dispensers ignorem a verificação de permissão. Os ovos naturais de dragão não são modificados. Fantasma e raposa exigem invocação no Inferno; restrições originais de espaço, proteção e modo permanecem. Fera de magma retirada, javali e golem não fazem parte do catálogo. Animais comuns não são concedidos no BioTec. A interface usa o formspec nativo existente, sem patch do motor. Teste de lógica e integração simulada; aparência no cliente ainda pendente.

### Criação direta de mundos

O botão **Criar e jogar** salva as regras V7 e inicia a partida local imediatamente, usando o índice bruto do mundo recém-criado identificado pelo caminho. Nome, semente opcional, quatro tipos de mundo, Criativo e Hardcore ficam na mesma tela. Não inicia se a criação, gravação ou localização do mundo falhar. A lista de mundos permanece para reabrir partidas existentes. Testes simulam as quatro modalidades, índice filtrado, Enter, erros e cancelamento; execução gráfica Windows requer teste no cliente.

## V8 — sociedade espiritual e novas ilhas infernais

Novos mundos V8 recebem ilhas infernais grandes (raio 65–80) e menores, com lagos de lava irregulares apoiados em rocha. Aldeias reservam terraços separados da lava. Quatro moradores por aldeia: comerciante, ancião com missões, morador e guarda ou raposa violenta. Identidade, profissão e variante visual persistem. NPCs usam busca de caminho limitada, patrulham, fogem ou reagem a ataques, com comportamento hostil no BioTec. Fantasmas mortos por jogadores deixam fragmentos espirituais; comerciantes trocam fragmentos por frutas e blocos, anciãos concedem espada e armadura espiritual em três entregas persistentes por jogador e morador. Itens de armadura usam API nativa de equipamento. Quatro visuais de personagem e raposa refinada; malhas ainda estáticas, sem animação esquelética. V7 e anteriores mantêm a geração antiga; NPCs e itens são atualizados. Preços, dano e população são provisórios. Teste gráfico e navegação real ainda necessários.

## V9 — aldeias destruídas e defesa espiritual

Somente ilhas grandes elegíveis têm chance de aldeia (50% por semente); 30% dessas estruturas são ruínas, sem moradores, telhados destruídos e paredes quebradas. V8 e anteriores mantêm geração anterior. Guardas garantidos nas aldeias novas; moradores comuns podem ser violentos, sem substituir os guardas. Guardas portam representação da espada espiritual na forma humana e atacam fantasmas com 8 HP de dano; civis fogem, fantasmas perseguem e atacam moradores. O olhar do jogador continua paralisando o fantasma, NPCs não contam como observadores. Fragmentos continuam reservados a mortes causadas por jogadores. Combate e aparência ainda exigem teste dentro do cliente; números são provisórios.
