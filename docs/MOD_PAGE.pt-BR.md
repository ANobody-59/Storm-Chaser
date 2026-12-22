# Storm Chaser: mod page text (Brazilian Portuguese, pt-BR)

Copy everything under the line into the mod site's description. Before you
post, replace the two `VIRUSTOTAL-LINK` placeholders with the links from the
GitHub release notes for the version you're uploading.

---

**Ideias e relatos de bugs:** https://github.com/ANobody-59/Storm-Chaser/issues (os comentários daqui também são lidos)

# Storm Chaser

**THIS MOD IS 100% VIBECODED.** **(ESTE MOD FOI 100% FEITO COM VIBE CODING.)** Cada linha de código e cada asset feito para ele foi escrito por IA (Claude e seus subagentes), com direção e testes de jogo de A Nobody.

Persiga furacões e tornados experimentais por toda Leonida, filme tudo com o celular, faça live para um chat que reage ao que você está vendo e venda as filmagens por dinheiro de verdade dentro do jogo.

**Recursos**
- Tempestades de tempestade tropical até categoria 5, cada uma com cinco zonas e clima correspondente
- Tornados EF2 e EF4 [EXPERIMENTAL]
- Filmagem pelo celular com overlay LIVE estilo Snapmatic, espectadores, gorjetas e chat da tempestade
- Biblioteca de filmagens; as filmagens são vendidas por dinheiro de verdade do jogo
- Painel Chaser HQ (F6): entrar ao vivo, vender filmagens, comprar veículos de perseguição, configurações
- Página Storm Chaser no VISE Menu (F4 > Extensions & Custom Menus): tempestades, live, veículo e configurações
- Pose de filmagem para screenshots no modo foto (na página do VISE Menu)
- Sete veículos de perseguição, entregues por um motorista que vem ali de perto (F8)
- Estação de radar na van (F7)
- Vento, rajadas, derrubadas, raios e destroços voando
- Sirenes de tempestade perto do olho e ao longo da rota prevista
- Pedestres e trânsito entram em pânico perto do olho
- Opcional, NÃO TESTADO: seu chat real da Twitch no overlay, com filtro de chat e a moderação da Twitch mantida (ainda não testado com uma live de verdade)

**Requisitos**
- GTA VI build 1.0.2.1
- VISE 0.9.1 com scripting Luau
- No `vise.ini`, defina `frame_gen_compat = off` (desliga a geração de quadros; os overlays precisam disso)

**Limitações conhecidas**
- A geração de quadros precisa estar desligada (`frame_gen_compat = off`); uma interface compatível com frame gen está nos planos
- A câmera do celular não funciona em veículos (o jogo bloqueia); no lugar dela, quem filma é a dashcam do veículo de perseguição
- Os tornados são experimentais: o funil parece escuro e ainda pulsa um pouco
- O chat da Twitch ainda não foi testado com uma live de verdade

**Instalação:** copie a pasta `scripts` para a sua pasta do VISE. Para o chat da Twitch, copie também os dois arquivos de `plugins` para a pasta `plugins` do VISE e coloque o nome do seu canal no `storm_twitch.ini`.

**É seguro?**
- O mod é feito de scripts Luau em texto puro, além de imagens, sons e fontes.
- O único arquivo de programa é o plugin opcional da Twitch, compilado a partir de código público pelo GitHub Actions.
- VirusTotal, plugin da Twitch: VIRUSTOTAL-LINK
- VirusTotal, download completo: VIRUSTOTAL-LINK
- O plugin não tem assinatura de código, então alguns antivírus podem acusá-lo. Ele é opcional; se preferir, não instale.

**Código-fonte e documentação:** https://github.com/ANobody-59/Storm-Chaser

**Bugs e ideias:** https://github.com/ANobody-59/Storm-Chaser/issues (para bugs, anexe o `vise.log` da sua pasta do VISE)

**Créditos:** A Nobody (ideia, direção e testes). Código por Claude (Anthropic) e seus subagentes. Fontes Barlow por The Barlow Project Authors (SIL Open Font License). Feito sobre o VISE.

Storm Chaser é um mod feito por fãs, sem afiliação nem endosso da Rockstar Games ou da Take-Two Interactive.
