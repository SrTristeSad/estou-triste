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

Primeira integração do menu nativo e scripts de preparação Windows adicionados. A execução gráfica e a compilação do motor ainda precisam ser validadas. O menu inicial é estrutural; a arte final aprovada ainda não está incorporada.

## Preparar e jogar no Windows

Instale Git e use PowerShell 5.1 ou superior. Na raiz deste repositório:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/prepare-windows.ps1
```

O script usa o binário oficial Windows x64 do Luanti 5.18.1 e baixa o código do VoxeLibre 0.92.4 do Mesehub. Aplica apenas a integração de menu deste repositório. Execute `dist/windows/JOGAR.bat`. Para obter também os fontes do motor, use `-FetchEngineSource`. Não é uma compilação nova do C++.

O nome comercial continua indefinido. Os diretórios de distribuição e dependências baixadas não são versionados. A geração de mundos ainda é a original do VoxeLibre; as novas mecânicas não foram implementadas.
