@icon("res://addons/at-icons/node/brain.svg")
extends Node
class_name SimuladorCarrera

const GODPILOT = preload("uid://bkdmfe7dwaw4q")
const CRISTIAN = preload("uid://dfni46jgakjn1")

const CLIO = preload("uid://dn24e1vpgo35x")
const WHATSAPP_CAR = preload("uid://h224g3v14mm2")


const TIEMPO_PIT_STOP_BASE = 28.0           # segundos fijos
const DISTANCIA_REBASE_METROS = 15.0   # qué tan cerca deben estar para intentar rebase
const FACTOR_DESGASTE_CURVA = 2.5
const FACTOR_DESGASTE_RECTA = 1.0

const FACTOR_VELOCIDAD_CURVA_ESTILO = {
	Piloto.EstiloConduccion.RELAJADO: 0.92,
	Piloto.EstiloConduccion.TACTICO: 1.0,
	Piloto.EstiloConduccion.AGRESIVO: 1.08,
}
const FACTOR_DESGASTE_ESTILO = {
	Piloto.EstiloConduccion.RELAJADO: 0.8,
	Piloto.EstiloConduccion.TACTICO: 1.0,
	Piloto.EstiloConduccion.AGRESIVO: 1.35,
}
const FACTOR_POTENCIAL_ESTILO = {
	Piloto.EstiloConduccion.RELAJADO: 0.85,
	Piloto.EstiloConduccion.TACTICO: 1.0,
	Piloto.EstiloConduccion.AGRESIVO: 1.25,
}
const FACTOR_RIESGO_ESTILO = {
	Piloto.EstiloConduccion.RELAJADO: 0.5,
	Piloto.EstiloConduccion.TACTICO: 1.0,
	Piloto.EstiloConduccion.AGRESIVO: 1.8,
}

const PROB_BASE_CURVA = 0.03    # probabilidad/seg por cada 100% de exceso de velocidad — arrancá bajo y ajustá jugando
const PROB_BASE_REBASE = 0.02   # probabilidad por intento de rebase, ya escalada por riesgo

enum GravedadAccidente { LEVE, GRAVE }
const PENALIZACION_LEVE_SEGUNDOS = Vector2(5.0, 15.0)

signal accidente_ocurrido(estado: EstadoPilotoCarrera, gravedad: GravedadAccidente)

const TAMAÑO_CREW_MAXIMO = 4

const MODIFICADOR_MEJOR_MECANICO = 0.75
const MODIFICADOR_PEOR_MECANICO = 1.3
const MODIFICADOR_SIN_MECANICO = 1.5

# Rendimientos decrecientes: cada mecánico extra ayuda, pero cada vez menos
const FACTORES_TAMAÑO_CREW = {
	1: 1.15,
	2: 1.0,
	3: 0.9,
	4: 0.85,
}

@export var pista: PistaBase

var estados: Array[EstadoPilotoCarrera] = []
var pilotos_terminados: Array[EstadoPilotoCarrera] = [] # orden de llegada
var estados_ordenados: Array[EstadoPilotoCarrera] = []
var estrategia_ia: EstrategiaIA
var velocidad_sim: float = 1.0
var corriendo: bool = false
var index_jugador: int = -1  # índice en `estados` que controla el jugador


var mecanicos: Array[Mecanico]

signal carrera_comenzada
signal vuelta_completada(estado: EstadoPilotoCarrera)
signal pit_stop_realizado(estado: EstadoPilotoCarrera, es_jugador: bool)
signal rebase_ocurrido(atacante: EstadoPilotoCarrera, defensor: EstadoPilotoCarrera, exito: bool)
signal carrera_terminada(resultados: Array)
signal ruedas_gastadas(vida)

signal progreso_actualizado  # la UI escucha esto

func carrera_ejemplo(p) -> void:
	var cantidad_corredores = 15
	var participantes: Array[Dictionary]
	
	for c in cantidad_corredores:
		#var autorand = randi_range(0,1)
		var mecanicosgen: Array[Mecanico] = []
		var auto_instancia = WHATSAPP_CAR.duplicate(true)
		participantes.append({"piloto":Juego.generar_piloto_simple(), "auto": auto_instancia, "mecanicos":mecanicosgen})

	if Juego.get_piloto_seleccionado() != null and Juego.get_auto_seleccionado() != null:
		var mecanicosgen: Array[Mecanico] = []
		participantes.append({"piloto":Juego.get_piloto_seleccionado(), "auto": Juego.get_auto_seleccionado(), "mecanicos":Juego.get_mecanicos()})
		
	else:
		var pilotogen = Juego.get_piloto_seleccionado()
		var mecanicosgen: Array[Mecanico] = []
		var auto_instancia = WHATSAPP_CAR.duplicate(true)
		mecanicosgen.append(Juego.generar_mecanico())
		mecanicosgen.append(Juego.generar_mecanico())
		mecanicosgen.append(Juego.generar_mecanico())
		mecanicosgen.append(Juego.generar_mecanico())
		participantes.append({"piloto":Juego.generar_piloto_simple(), "auto": auto_instancia, "mecanicos":mecanicosgen})

	iniciar(p,participantes,len(participantes) - 1)

const RUTA_AUTOS = "res://resources/autitardos/"
var autos_rivales: Array[Auto] = []

# Los rivales usan autos del catálogo (los mismos que se venden en la tienda),
# así la parrilla es mezclada y el jugador con un auto barato puede competir.
func _cargar_autos_rivales() -> void:
	autos_rivales.clear()
	var dir = DirAccess.open(RUTA_AUTOS)
	if not dir:
		push_error("No se pudo abrir " + RUTA_AUTOS)
		return
	dir.list_dir_begin()
	var nombre_archivo = dir.get_next()
	while nombre_archivo != "":
		if not dir.current_is_dir() and not nombre_archivo.begins_with("."):
			# En el juego exportado los recursos aparecen como ".tres.remap"
			var limpio = nombre_archivo.trim_suffix(".remap")
			if limpio.ends_with(".tres") or limpio.ends_with(".res"):
				var recurso = load(RUTA_AUTOS.path_join(limpio))
				if recurso is Auto and not autos_rivales.has(recurso):
					autos_rivales.append(recurso)
		nombre_archivo = dir.get_next()
	dir.list_dir_end()

func _auto_rival() -> Auto:
	if autos_rivales.is_empty():
		_cargar_autos_rivales()
	var base: Auto = WHATSAPP_CAR
	if not autos_rivales.is_empty():
		base = autos_rivales.pick_random()
	var auto_instancia: Auto = base.duplicate(true)
	auto_instancia.ruedas = base.ruedas.duplicate(true)
	auto_instancia.motor = base.motor.duplicate(true)
	auto_instancia.ruedas.restaurar()
	return auto_instancia

func carrera(p:PistaBase,mec:Array[Mecanico], pilotojug:Piloto, autojug:Auto) -> void:
	var cantidad_corredores = 19
	var participantes: Array[Dictionary]
	for c in cantidad_corredores:
		var mecanicosgen: Array[Mecanico] = []
		var auto_instancia = _auto_rival()
		
		participantes.append({"piloto":Juego.generar_piloto_simple(), "auto": auto_instancia, "mecanicos":mecanicosgen})
		
	# El auto del jugador se copia para no modificar el recurso original
	# (si no, el desgaste pasaba a la carrera siguiente y a los rivales)
	var auto_jugador: Auto = autojug.duplicate(true)
	auto_jugador.ruedas = autojug.ruedas.duplicate(true)
	auto_jugador.motor = autojug.motor.duplicate(true)
	auto_jugador.ruedas.restaurar()
	participantes.append({"piloto":pilotojug, "auto": auto_jugador, "mecanicos":mec})

	iniciar(p,participantes,len(participantes) - 1)

func iniciar(p: PistaBase, participantes: Array, idx_jugador: int) -> void:
	pista = p
	estados.clear()
	estrategia_ia = EstrategiaIA.new()
	index_jugador = idx_jugador
	

	for i in participantes.size():
		var e = EstadoPilotoCarrera.new()
		e.piloto = participantes[i].piloto
		e.auto_data = participantes[i].auto
		e.mecanicos_asignados = participantes[i].mecanicos
		var estilo_random: Piloto.EstiloConduccion = randi_range(0, Piloto.EstiloConduccion.size() - 1)
		e.estilo = estilo_random
		e.lugar = i + 1
		e.progreso_metros += e.lugar * 16
		if i == index_jugador:
			e.estilo = Piloto.EstiloConduccion.TACTICO
			e.jugador = true
		estados.append(e)
	
	estados_ordenados = _actualizar_lugares()
	progreso_actualizado.emit(estados_ordenados)
	
	carrera_comenzada.emit()
	
	corriendo = true


func _process(delta: float) -> void:
	if not corriendo: 
		return
		
	var delta_time = delta * velocidad_sim
	var longitud_pista = pista.longitud_total_metros()
	var longitud_carrera = longitud_pista * pista.vueltas
	
	for i in estados.size():
		var estado = estados[i]
		if estado.termino:
			continue
			
		if estado.accidentado:
			_calcular_tiempo_accidente(estado, delta)
			continue
			
		if estado.en_boxes:
			_procesar_boxes(estado, delta_time)
			continue
		
		if estado.entrar_a_boxes:
			var posicion = estado.progreso_en_vuelta_actual(longitud_pista)
			var pos_antes = estado.progreso_en_vuelta_actual(longitud_pista)
			_avanzar_estado(estado, delta_time, longitud_pista)
			var pos_despues = estado.progreso_en_vuelta_actual(longitud_pista)
			if pos_antes <= pista.boxes and pos_despues >= pista.boxes:
				entrar_boxes(estado)
		else:
			_avanzar_estado(estado, delta_time, longitud_pista)
		
		
		if i != index_jugador and not estado.en_boxes and not estado.entrar_a_boxes:
			_evaluar_pit_ia(estado, longitud_pista, longitud_carrera)
			
		
		_verificar_llegada(estado,pista)
		
	_chequear_rebases()
	estados_ordenados = _actualizar_lugares()
	progreso_actualizado.emit(estados_ordenados)
	ruedas_gastadas.emit(get_estado_jugador().auto_data.ruedas.porcentaje_vida() * 100)
	

	if _todos_terminaron():
		carrera_terminada.emit(estados_ordenados, get_estado_jugador())
		corriendo = false

func _calcular_tiempo_pit_stop(estado: EstadoPilotoCarrera) -> float:
	var crew = estado.mecanicos_asignados
	if crew.is_empty():
		return TIEMPO_PIT_STOP_BASE * MODIFICADOR_SIN_MECANICO
		
	var suma_habilidad = 0
	for m in crew:
		suma_habilidad += m.habilidad
	var promedio = float(suma_habilidad) / crew.size()

	var t = clamp((promedio - 1.0) / 99.0, 0.0, 1.0)
	var factor_habilidad = lerp(MODIFICADOR_PEOR_MECANICO, MODIFICADOR_MEJOR_MECANICO, t)

	var tamaño = clamp(crew.size(), 1, TAMAÑO_CREW_MAXIMO)
	var factor_tamaño = FACTORES_TAMAÑO_CREW.get(tamaño, 1.0)
	
	return TIEMPO_PIT_STOP_BASE * factor_habilidad * factor_tamaño


func _procesar_boxes(estado: EstadoPilotoCarrera, dt: float) -> void:
	estado.tiempo_restante_boxes -= dt
	if estado.tiempo_restante_boxes <= 0.0:
		estado.en_boxes = false
		estado.auto_data.ruedas.restaurar()
		var es_jugador = estados.find(estado) == index_jugador
		pit_stop_realizado.emit(estado, es_jugador)

func _factor_desgaste_promedio_pista() -> float:
	var largo_total = 0.0
	var ponderado = 0.0
	for s in pista.segmentos:
		var factor: float
		if s.tipo == SegmentoPista.TIPO.RECTA:
			factor = FACTOR_DESGASTE_RECTA
		else:
			match s.angulo:
				1: factor = FACTOR_DESGASTE_CURVA
				2: factor = FACTOR_DESGASTE_CURVA - 0.5
				3: factor = FACTOR_DESGASTE_CURVA - 0.1
				_: factor = FACTOR_DESGASTE_CURVA
		largo_total += s.longitud
		ponderado += s.longitud * factor
	return ponderado / largo_total if largo_total > 0.0 else 1.0

func _desgaste_estimado_por_vuelta(estado: EstadoPilotoCarrera) -> float:
	var ruedas = estado.auto_data.ruedas
	var km_por_vuelta = pista.longitud_total_metros() / 1000.0
	var desgaste_absoluto = km_por_vuelta * ruedas.desgaste_por_km * _factor_desgaste_promedio_pista() * FACTOR_DESGASTE_ESTILO[estado.estilo]
	return desgaste_absoluto / ruedas.vida_max


func _evaluar_pit_ia(estado: EstadoPilotoCarrera, longitud_pista: float, longitud_carrera: float) -> void:
	var vueltas_restantes = pista.vueltas - estado.vuelta_actual
	var desgaste_por_vuelta = _desgaste_estimado_por_vuelta(estado)
	if estrategia_ia.debe_entrar_boxes(estado, vueltas_restantes, desgaste_por_vuelta):
		estado.entrar_a_boxes = true

func entrar_boxes_jugador() -> void:
	var estado_jugador = get_estado_jugador()
	if estado_jugador != null:
		if estado_jugador.entrar_a_boxes == false and estado_jugador.en_boxes == false:
			estado_jugador.entrar_a_boxes = true
		elif estado_jugador.entrar_a_boxes:
			estado_jugador.entrar_a_boxes = false

func get_estado_boxes_jugador():
	var estado_jugador = get_estado_jugador()
	if estado_jugador.entrar_a_boxes == false and estado_jugador.en_boxes == false:
		return 1
	if estado_jugador.entrar_a_boxes:
		return 2
	if estado_jugador.en_boxes:
		return 3

func entrar_boxes(estado: EstadoPilotoCarrera) -> void:
	estado.en_boxes = true
	estado.entrar_a_boxes = false 
	estado.tiempo_restante_boxes = _calcular_tiempo_pit_stop(estado)

func _avanzar_estado(estado: EstadoPilotoCarrera, dt: float, longitud_pista: float) -> void:
	var metros_en_vuelta = estado.progreso_en_vuelta_actual(longitud_pista)
	var segmento = pista.get_segmento_en(metros_en_vuelta)

	var velocidad = _calcular_velocidad(estado, segmento)
	estado.velocidad_actual = velocidad

	var metros_recorridos = (velocidad / 3.6) * dt
	estado.progreso_metros += metros_recorridos
	estado.tiempo_total += dt

	_aplicar_potencial(estado, segmento, dt)
	_aplicar_desgaste(estado, segmento, metros_recorridos)
	_chequear_riesgo_curva(estado, segmento, velocidad, dt)
	_chequear_nueva_vuelta(estado, longitud_pista)

func _calcular_velocidad(estado: EstadoPilotoCarrera, segmento: SegmentoPista) -> float:
	var motor = estado.auto_data.motor
	var ruedas = estado.auto_data.ruedas

	if segmento.tipo == SegmentoPista.TIPO.RECTA:
		return min(motor.velocidad_maxima, segmento.velocidad_max) * ruedas.modificador_rendimiento()
	else:
		var eficiencia = clamp(
			float(estado.piloto.habilidad) / float(segmento.habilidad_requerida),
			0.5, 1.0
		)
		var velocidad_angulo = 1.0
		match segmento.angulo:
			1:
				velocidad_angulo = 1.0
			2:
				velocidad_angulo = 1.2
			3:
				velocidad_angulo = 1.5
		var velocidad_base = float(motor.aceleracion * velocidad_angulo) * eficiencia * ruedas.modificador_rendimiento()
		return velocidad_base * FACTOR_VELOCIDAD_CURVA_ESTILO[estado.estilo]

func _aplicar_potencial(estado: EstadoPilotoCarrera, segmento: SegmentoPista, dt: float) -> void:
	if segmento.tipo == SegmentoPista.TIPO.RECTA:
		estado.potencial += float(estado.piloto.experiencia) * 0.1 * dt  * FACTOR_POTENCIAL_ESTILO[estado.estilo]
	else:
		estado.potencial = 0.0

func _aplicar_desgaste(estado: EstadoPilotoCarrera, segmento: SegmentoPista, metros: float) -> void:
	var km = metros / 1000.0
	var factor: float
	if segmento.tipo == SegmentoPista.TIPO.RECTA:
		factor = FACTOR_DESGASTE_RECTA
	else:
		match segmento.angulo:
			1:
				factor = FACTOR_DESGASTE_CURVA
			2:
				factor = FACTOR_DESGASTE_CURVA - 0.5
			3:
				factor = FACTOR_DESGASTE_CURVA - 0.1
			_:
				factor = FACTOR_DESGASTE_CURVA
		
	factor *= FACTOR_DESGASTE_ESTILO[estado.estilo]
	estado.auto_data.ruedas.aplicar_desgaste(km, factor)

func _chequear_nueva_vuelta(estado: EstadoPilotoCarrera, longitud_pista: float) -> void:
	var vuelta_calculada = int(estado.progreso_metros / longitud_pista) + 1
	if vuelta_calculada > estado.vuelta_actual:
		estado.vuelta_actual = vuelta_calculada
		vuelta_completada.emit(estado)

func _chequear_rebases() -> void:
	for i in estados.size():
		for j in estados.size():
			if i == j:
				continue
			var a = estados[i]
			var b = estados[j]
			if a.en_boxes or b.en_boxes or a.termino or b.termino:
				continue

			var distancia = a.progreso_metros - b.progreso_metros
			# Solo el que va detrás puede intentar rebasar al que va adelante
			if distancia < 0 and abs(distancia) < DISTANCIA_REBASE_METROS:
				_intentar_rebase(a, b)

func _intentar_rebase(atacante: EstadoPilotoCarrera, defensor: EstadoPilotoCarrera) -> void:
	var longitud_pista = pista.longitud_total_metros()
	var metros_en_vuelta = atacante.progreso_en_vuelta_actual(longitud_pista)
	var segmento = pista.get_segmento_en(metros_en_vuelta)

	if segmento.tipo != SegmentoPista.TIPO.RECTA:
		return  # rebases solo en recta por ahora

	var ventaja = atacante.potencial - defensor.potencial
	var defensa = float(defensor.piloto.agresividad) * randf_range(0.8, 1.2)

	if ventaja > defensa:
		var temp = atacante.progreso_metros
		atacante.progreso_metros = defensor.progreso_metros + 0.5
		defensor.progreso_metros = temp - 0.5
		atacante.potencial = 0.0
		rebase_ocurrido.emit(atacante, defensor, true)
		_chequear_riesgo_rebase(atacante, defensor)
	elif ventaja > defensa * 0.7:
		atacante.potencial *= 0.5
		defensor.potencial *= 0.5
		rebase_ocurrido.emit(atacante, defensor, false)
		_chequear_riesgo_rebase(atacante, defensor)

func _actualizar_lugares():
	# separar quiénes siguen en carrera
	var en_pista: Array[EstadoPilotoCarrera] = []
	var retirados: Array[EstadoPilotoCarrera] = []
	
	for estado in estados:
		if not estado.termino:
			en_pista.append(estado)
		if estado.dnf:
			retirados.append(estado)

	en_pista.sort_custom(_comparar_progreso)
	retirados.sort_custom(_comparar_progreso)
	
	var lugar_actual = 1
	for estado in pilotos_terminados:
		estado.lugar = lugar_actual
		lugar_actual += 1
	for estado in en_pista:
		estado.lugar = lugar_actual
		lugar_actual += 1
	for estado in retirados:
		estado.lugar = lugar_actual
		lugar_actual += 1
	
	var orden_completo: Array[EstadoPilotoCarrera] = []
	orden_completo.append_array(pilotos_terminados)
	orden_completo.append_array(en_pista)
	orden_completo.append_array(retirados)
	return orden_completo

func _comparar_progreso(a: EstadoPilotoCarrera, b: EstadoPilotoCarrera) -> bool:
	# tu criterio actual: más vueltas + más progreso_metros primero
	if a.vuelta_actual != b.vuelta_actual:
		return a.vuelta_actual > b.vuelta_actual
	return a.progreso_metros > b.progreso_metros

func _verificar_llegada(estado: EstadoPilotoCarrera, pista: PistaBase):
	if estado.termino:
		return # ya está registrado, no lo toques de nuevo

	if estado.vuelta_actual > pista.vueltas:
		estado.termino = true
		pilotos_terminados.append(estado) # se registra en orden de llegada, para siempre

func _todos_terminaron() -> bool:
	for e in estados:
		if not e.termino:
			return false
	return true

func get_estado_jugador() -> EstadoPilotoCarrera:
	if index_jugador < 0 or index_jugador >= estados.size():
		return null
	return estados[index_jugador]

func set_estilo_jugador(estilo: Piloto.EstiloConduccion) -> void:
	var e = get_estado_jugador()
	if e != null:
		e.estilo = estilo

func _riesgo_base(estado: EstadoPilotoCarrera) -> float:
	var agresividad_norm = float(estado.piloto.agresividad) / 100.0
	var habilidad_norm = float(estado.piloto.habilidad) / 100.0
	var riesgo = agresividad_norm * FACTOR_RIESGO_ESTILO[estado.estilo]
	riesgo *= (1.0 - habilidad_norm * 0.6)
	return clamp(riesgo, 0.0, 1.0)

func _chequear_riesgo_curva(estado: EstadoPilotoCarrera, segmento: SegmentoPista, velocidad_real: float, dt: float) -> void:
	if segmento.tipo != SegmentoPista.TIPO.CURVA:
		return

	var exceso = (velocidad_real / float(segmento.velocidad_max)) - 1.0
	var riesgo_desgaste = _riesgo_desgaste_ruedas(estado)
	if exceso <= 0.0:
		return

	var chance = _riesgo_base(estado) * (exceso + riesgo_desgaste) * PROB_BASE_CURVA * dt
	if randf() < chance:
		var gravedad = GravedadAccidente.GRAVE if exceso > 0.5 else GravedadAccidente.LEVE
		_provocar_accidente(estado, gravedad)

func _riesgo_desgaste_ruedas(estado: EstadoPilotoCarrera) -> float:
	# 0.0 mientras el rendimiento esté intacto (>50% vida), sube hasta 0.5 con gomas muertas
	return 1.0 - estado.auto_data.ruedas.modificador_rendimiento()

func _chequear_riesgo_rebase(atacante: EstadoPilotoCarrera, defensor: EstadoPilotoCarrera) -> void:
	var ventaja = atacante.potencial - defensor.potencial
	var defensa = float(defensor.piloto.agresividad)
	var chance = _riesgo_base(atacante) * PROB_BASE_REBASE
	chance *= 1.0 - clamp(abs(ventaja - defensa) / max(ventaja, defensa, 0.01), 0.0, 1.0)
	chance *= (1.0 + _riesgo_desgaste_ruedas(atacante) * 2.0)
	if randf() < chance:
		_provocar_accidente(atacante, GravedadAccidente.LEVE)

func _provocar_accidente(estado: EstadoPilotoCarrera, gravedad: GravedadAccidente) -> void:
	accidente_ocurrido.emit(estado, gravedad)
	match gravedad:
		GravedadAccidente.LEVE:
			var perdida_tiempo = randf_range(PENALIZACION_LEVE_SEGUNDOS.x, PENALIZACION_LEVE_SEGUNDOS.y)
			estado.accidentado = true
			estado.tiempo_recuperacion_restante = perdida_tiempo
			estado.velocidad_actual = 0.0
			estado.potencial = 0.0
		GravedadAccidente.GRAVE:
			estado.termino = true
			estado.dnf = true
			estado.velocidad_actual = 0.0

func _calcular_tiempo_accidente(estado: EstadoPilotoCarrera, dt: float):
	if estado.tiempo_recuperacion_restante <= 0.0:
		estado.accidentado = false
		return
	
	estado.tiempo_recuperacion_restante -= dt
