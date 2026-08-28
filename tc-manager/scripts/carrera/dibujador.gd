@tool
extends Node2D



const CIRCLE = preload("uid://b3gglwjddwpfl")
const CIRCLE_RED = preload("uid://k7yaqg7tt7b4")
const WRENCH = preload("uid://cik3jkita2l11")
const FLAG_CHECKERED = preload("uid://droi8jqbfw4m")


func _draw() -> void:
	dibujar_segmentos(_get_pista())
	dibujar_puntos(_get_pista())

func _get_pista() -> PistaBase:
	return get_parent() as PistaBase

func dibujar_segmentos(pista: PistaBase) -> void:
	if not pista.debug_segmentos:
		return
	
	var longitud_path := pista.path.curve.get_baked_length()
	var longitud_sim := pista.longitud_total_metros()

	if longitud_path <= 0.0 or longitud_sim <= 0.0:
		return

	for metro in range(int(longitud_sim)):
		var ratio := float(metro) / longitud_sim
		var distancia_path := ratio * longitud_path

		var posicion_path := pista.path.curve.sample_baked(distancia_path)
		var posicion_global := pista.path.to_global(posicion_path)
		var posicion_local := to_local(posicion_global)

		var segmento := pista.get_segmento_en(metro)

		if segmento == null:
			continue

		if segmento.tipo == segmento.TIPO.RECTA:
			draw_circle(posicion_local, 2, Color.WHITE, true)

		elif segmento.tipo == segmento.TIPO.CURVA:
			draw_circle(posicion_local, 2, Color.RED, true)
		
		if metro == 0:
			var total = 0.0
			for s in pista.segmentos: 
				total += s.longitud
			print(total)

func dibujar_puntos(pista: PistaBase) -> void:
	if not pista.debug_puntos:
		return
	
	var longitud_path := pista.path.curve.get_baked_length()
	var longitud_sim := pista.longitud_total_metros()

	if longitud_path <= 0.0 or longitud_sim <= 0.0:
		return

	for metro in range(int(longitud_sim)):
		var ratio := float(metro) / longitud_sim
		var distancia_path := ratio * longitud_path

		var posicion_path := pista.path.curve.sample_baked(distancia_path)
		var posicion_global := pista.path.to_global(posicion_path)
		var posicion_local := to_local(posicion_global)
		
		
	
	
		var segmento := pista.get_segmento_en(metro)

		if metro == pista.boxes:
			draw_texture(WRENCH,posicion_local)
		if metro ==  pista.boxes_salida:
			draw_texture(WRENCH,posicion_local,Color.ORANGE)
		if metro == 0:
			draw_texture(FLAG_CHECKERED,posicion_local)
			
