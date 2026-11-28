# TC Manager

Simulador de gestión de un equipo de automovilismo hecho con **Godot 4** y **GDScript**.
El jugador administra su dinero, contrata pilotos y mecánicos, compra autos y compite en carreras simuladas, donde sus decisiones (estilo de manejo, momento de entrar a boxes, mecánicos asignados) influyen en el resultado.

Proyecto final de la materia *Proyecto y Diseño e Implementación de Sistema Computacional*.


![Carrera](./docs/capturas/carrera.png)

## Características

- **Gestión del equipo:** contratación de pilotos y mecánicos, entrenamiento, tienda de autos y noticias del día.
- **Simulación de carreras:** 20 participantes (el jugador y 19 rivales) en dos pistas reales: Obligado y Spa-Francorchamps.
- **Estilos de manejo:** Relajado, Táctico y Agresivo, con efecto sobre velocidad en curva, desgaste de ruedas, rebases y riesgo de accidente.
- **Boxes y mecánicos:** el tiempo de parada depende de la cantidad y la habilidad de los mecánicos asignados.
- **Accidentes y abandonos:** choques leves (penalización de tiempo) y graves (DNF).
- **IA de rivales:** cada rival decide cuándo entrar a boxes según el desgaste de sus ruedas y su estilo.
- **Economía básica:** premios por puesto, costos de contratación y de compra de autos.

## Cómo ejecutarlo

### Requisitos

- [Godot Engine 4](https://godotengine.org/download) (versión estable 4.7).

### Pasos

1. Clonar el repositorio:
   ```bash
   git clone https://github.com/ambient7/tc-manager
   ```
2. Abrir Godot, elegir **Importar** y seleccionar el archivo `project.godot`.
3. Ejecutar el proyecto con **F5**.

También se puede jugar sin instalar el motor con el ejecutable exportado 

## Cómo jugar

1. En el menú principal, usá las pestañas **Contratar**, **Tienda** y **Equipo** para armar el equipo y elegir el auto.
2. Avanzá los días con **Terminar día** para que se actualicen las noticias y los candidatos disponibles.
3. Con **Carrera Custom** elegí pista, piloto, auto y mecánicos, y comenzá la carrera.
4. Pantalla de resultados: el puesto determina el premio, y el piloto gana experiencia y habilidad.

### Controles de carrera

| Control | Función |
|---|---|
| x0 / x1 / x2 | Pausa, velocidad normal y velocidad doble de la simulación |
| Entrar a boxes | Pide la parada en la próxima entrada a boxes |
| Relajado / Táctico / Agresivo | Cambia el estilo de manejo del piloto |

## Estructura del proyecto

```
resources/
  autitardos/     Autos disponibles (también los usan los rivales)
  partes/         Motores y ruedas
  pistas/         Escenas de las pistas con sus segmentos
scripts/
  juego.gd        Autoload: estado global, dinero, generadores
  carrera/        Simulador, IA, estado de los pilotos, pista
  ui/             Ventanas y elementos de interfaz
scn/
  ventanas/       Escenas de las ventanas del juego
```

### Arquitectura

El proyecto separa datos, lógica y visualización:

- **Datos:** clases que extienden `Resource` (`Piloto`, `Mecanico`, `Auto`, `Motor`, `Ruedas`, `Equipo`, `SegmentoPista`).
- **Estado global:** autoloads `Juego` y `NoticiasBd`.
- **Lógica de carrera:** `SimuladorCarrera` calcula todo y se comunica con la interfaz solo por señales; `EstrategiaIA` decide las paradas de los rivales.
- **Visualización:** la escena de carrera y las ventanas de gestión.

![Arquitectura](./docs/arquitectura.png)

La documentación completa (sistemas, bitácora de desarrollo, pruebas y limitaciones) está en la carpeta de campo del proyecto.

## Estado del proyecto

| Módulo | Estado |
|---|---|
| Gestión de equipo y pilotos | Hecho |
| Simulación de carreras | Hecho |
| Sistema económico | Parcial (premios y costos; falta cobro recurrente de salarios) |
| Desarrollo del automóvil | Parcial (falta mejora de piezas) |
| Calendario de temporada | Pendiente |
| Guardado y carga de partidas | Pendiente |

## Trabajo futuro

- Guardado y carga de partidas.
- Calendario de temporada.
- Mejora de piezas del auto.
- Salarios recurrentes.
- Nuevos circuitos, eventos aleatorios y patrocinadores.
- Mejoras en la inteligencia artificial.

## Créditos

- Elian Gabriel Benitez Ayala
- Alejo Nicolas Cueva
- Thiago Nicolas Espíndola Sánchez
- Gonzalo Silveira


