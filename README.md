# Base3D — projeto de jogo de ilhas

Base3D é o nome técnico interno. O nome comercial do jogo ainda não foi definido.

## Base existente

O desenvolvimento parte de [base-3d-em-lua](https://github.com/SrTristeSad/base-3d-em-lua), utilizando Luanti (C++) e VoxeLibre (Lua). O repositório original permanece preservado.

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

Repositório iniciado. O menu está aprovado conceitualmente, mas a integração, compilação e os testes ainda não foram realizados neste repositório.
