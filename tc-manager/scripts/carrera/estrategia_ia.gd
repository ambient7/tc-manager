class_name EstrategiaIA
extends RefCounted


const MARGEN_SEGURIDAD_VUELTAS_ESTILO = {
	Piloto.EstiloConduccion.RELAJADO: 2.5,
	Piloto.EstiloConduccion.TACTICO: 1.5,
	Piloto.EstiloConduccion.AGRESIVO: 0.5,
}


const UMBRAL_VIDA_CRITICA = 0.25
const UMBRAL_RENDIMIENTO_MINIMO = 0.7

func debe_entrar_boxes(estado: EstadoPilotoCarrera, vueltas_restantes: int, desgaste_por_vuelta: float) -> bool:
	if estado.en_boxes:
		return false

	var vida = estado.auto_data.ruedas.porcentaje_vida()
	var vueltas_que_aguanta_la_goma = vida / desgaste_por_vuelta if desgaste_por_vuelta > 0.0 else INF
	var margen = MARGEN_SEGURIDAD_VUELTAS_ESTILO.get(estado.estilo, 1.5)
	# No vale la pena entrar si es la última vuelta
	if vueltas_que_aguanta_la_goma <= min(margen, vueltas_restantes):
		return true

	if estado.auto_data.ruedas.modificador_rendimiento() < UMBRAL_RENDIMIENTO_MINIMO:
		return true

	return false
