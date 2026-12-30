# Operação Roneca 3D

Projeto novo e independente, sem vínculo com o projeto anterior.

## Fundação jogável
- Godot 4.4.1, renderizador Compatibility.
- Cenário 3D procedural com terreno, barreiras, iluminação e coberturas.
- Rafael com movimentação FPS, alternância para terceira pessoa, disparo por raycast, vida, munição e recarga.
- Cinco hostis com perseguição e ataque básico.
- HUD com objetivo, vida e munição.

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
3. Melhorar movimentação, combate e IA.
4. Criar campanha, aliados, veículos e objetivos.
5. Integrar modelos 3D, rigging, animações, texturas PBR e áudio profissional.
6. Otimizar e testar em aparelhos Android.

## Estado visual
A primeira fundação usa geometria procedural e materiais simples. Ainda não representa qualidade AAA. Assets 3D profissionais, animações, texturas PBR e áudio dedicado serão necessários para atingir esse padrão.
