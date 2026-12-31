# Operação Roneca 3D

Projeto novo e independente, sem vínculo com o projeto anterior.

## Fundação jogável
- Godot 4.4.1, renderizador Compatibility.
- Cenário 3D procedural com terreno, barreiras, iluminação e coberturas.
- Rafael com movimentação FPS, alternância para terceira pessoa, disparo por raycast, vida, munição e recarga.
- Cinco hostis com perseguição, verificação de linha de visão, ataque condicionado a visibilidade e desvio simples de obstáculos.
- Instalação militar ampliada com torre de observação, posto de comando, caminhão militar e posições de sacos de areia.
- Progressão da missão: neutralizar os cinco hostis, localizar a baliza verde e entrar na zona de extração para concluir a operação.
- Esquadrão com Helena, Marcos e Victor, modelos 3D procedurais, acompanhamento em formação, animação simples de caminhada, seleção do hostil vivo mais próximo e fogo de cobertura com verificação de linha de visão.
- HUD com objetivo, vida e munição, mira central e marcador visual breve de confirmação de acerto.
- Primeira exportação Android concluída com Godot 4.4.1; APK assinado e verificado pelo workflow do GitHub Actions. A validação final de jogabilidade ainda depende de teste em aparelho Android.

## Controles
### Android / touchscreen
- Direcional virtual no canto inferior esquerdo.
- Arrastar o lado direito da tela para olhar.
- ATIRAR, MIRAR, RECARREGAR e CÂMERA no canto inferior direito.

### Desktop
- WASD: movimentar
- Shift: correr
- Mouse: olhar
- Clique esquerdo: disparar
- R: recarregar
- V: alternar primeira/terceira pessoa
- Esc: liberar cursor

## Android
O repositório inclui um workflow GitHub Actions para importar, validar a inicialização e tentar exportar um APK Android. A exportação depende das export templates e do SDK configurados no runner. APK só será considerado pronto após build bem-sucedido e teste no aparelho.

## Próximas etapas
1. Validar scripts e build Godot no GitHub Actions.
2. Ajustar interface para diferentes proporções de tela.
3. Refinar navegação, combate e IA dos hostis.
4. Criar campanha, aliados, veículos e objetivos.
5. Melhorar navegação dos aliados com obstáculos, comportamento tático e ampliar novas áreas e objetivos de campanha.
6. Integrar modelos 3D, rigging, animações, texturas PBR e áudio profissional.
7. Otimizar e testar em aparelhos Android.

## Estado visual
A primeira fundação usa geometria procedural e materiais simples. Ainda não representa qualidade AAA. Assets 3D profissionais, animações, texturas PBR e áudio dedicado serão necessários para atingir esse padrão.
