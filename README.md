# SC Rebaixados 🚗🔧

Simulador 3D de carros brasileiros rebaixados para **Android**, feito em **Godot 4**, com física de condução, motor com curva de torque, câmbio, suspensão a ar e **batidas que amassam a lataria e quebram o carro** — no espírito do BeamNG Drive, mas leve o suficiente para rodar no celular.

## Carros disponíveis

| Carro | Motor | Tração | Estilo |
|---|---|---|---|
| VW Fusca 1300 | Traseiro a ar, 95 Nm | Traseira | Clássico |
| VW Brasília | Traseiro a ar, 105 Nm | Traseira | Clássico |
| Fiat Uno Mille Fire | 1.0 Fire, 86 Nm | Dianteira | Popular |
| VW Gol 1.6 Power | 1.6 AP, 145 Nm | Dianteira | Popular |
| VW Saveiro CS | 1.6, 155 Nm | Dianteira | Pickup |
| Fiat Strada Working | 1.4 Fire, 125 Nm | Dianteira | Pickup |
| Chevrolet Onix 1.0 Turbo | Turbo, 166 Nm | Dianteira | Moderno |

Cada carro tem peso, câmbio, altura de suspensão e comportamento próprios. O Fusca e a Brasília têm **motor atrás** — bata de ré e você quebra o motor de verdade!

## Como jogar

**No celular (touch):**
- **GÁS** / **FREIO** — acelerar e frear (segure o freio parado para dar ré)
- **◀ ▶** — direção
- **FREIO DE MÃO** — trava as rodas traseiras (drift!)
- **⬆︎ ⬇︎** — subir e baixar a suspensão a ar (rebaixar de verdade, até raspar)
- **▲ ▼** — marcha acima/abaixo (troca para câmbio manual)
- **AUTO** — volta para o câmbio automático
- **🔄** — respawn (desvirar e consertar) · **📷** — câmera · **🔊** — som · **🏠** — menu

**No PC:** `W/S` acelera e freia, `A/D` vira, `Espaço` freio de mão, `C` câmera, `R` respawn, `Esc` menu.

## Danos (estilo BeamNG simplificado)

- A lataria **deforma de verdade** no ponto do impacto: frente, lateral, teto e rodas amassam separadamente.
- Batidas na frente (ou atrás, no Fusca/Brasília) **reduzem a potência do motor**.
- Rodas danificadas perdem aderência e ficam **desalinhadas** (cambagem quebrada).
- Bater forte pode **puxar a direção para um lado** — o carro fica "com a geometria ruim".
- O freio de mão com dano de suspensão muda o comportamento do carro.

## Como rodar e gerar o APK

### 1. Abrir o projeto

1. Baixe o [Godot 4.3+](https://godotengine.org/download) (a versão normal já basta).
2. Abra o Godot → **Import** → selecione a pasta deste repositório (o arquivo `project.godot`).
3. Aperte **F5** para jogar no PC.

### 2. Exportar para Android (APK)

1. No Godot: **Editor → Manage Editor Settings → Export → Android**, e configure:
   - **Android SDK** (via [Android Studio](https://developer.android.com/studio) ou ferramentas de linha de comando);
   - **Debug keystore** (o Godot gera uma automaticamente se você clicar em "Generate").
2. **Project → Install Android Build Template** (opcional, só se for usar Gradle).
3. **Project → Export…** → selecione o preset **Android** já incluído (`export_presets.cfg`).
4. Clique em **Export Project** para gerar o `export/SCRebaixados.apk`, ou use o ícone de **Android one-click deploy** (botão de Android no canto superior direito) para instalar direto num celular conectado via USB.
5. No celular, permita "Instalar apps de fontes desconhecidas" para instalar o APK.

> Requisito: celular Android 5.0+ (API 21+). O projeto usa o renderer **Mobile** do Godot, otimizado para celulares.

## Estrutura do projeto

```
project.godot          → configurações (mobile, orientação paisagem)
export_presets.cfg     → preset de exportação Android
icon.svg               → ícone do jogo
scenes/
  menu.tscn            → cena do menu de carros
  world.tscn           → cena da pista de testes
scripts/
  car_data.gd          → catálogo dos 7 carros brasileiros
  game_state.gd        → estado global (carro escolhido)
  car.gd               → física do veículo, motor, câmbio, danos e deformação
  world.gd             → pista, rampas, obstáculos, câmera
  hud.gd               → HUD e controles touch
```

## Dicas de tunagem

Tudo está em `scripts/car_data.gd`: potência (`max_torque`), corte (`redline`), marchas (`gears`), peso, suspensão (`ride_height`) e aderência (`slip`). Quer um Uno turbado de 300 cv? É só aumentar o `max_torque`. 😎
