extends Node

# Parámetros de balance de la tienda de pilotos
const ESCALA_HABILIDAD_TIENDA = 10      # habilidad máxima = calidad del equipo * este valor
const SALARIO_POR_HABILIDAD_TIENDA = 200

var equipo: Equipo
var diaActual: int = 1
var pilotosDisponibles: Array[Piloto] = []
var mecanicos_disponibles: Array[Mecanico] = []

const NOMBRES = [
	"Adamo","Alejandro", "Alejo", "Alfonso", "Angel", "Antonio", "Arturo", 
	"Benjamin", "Bruno", "Carlos", "Cesar", "Cristian", 
	"Daniel", "David", "Diego", "Eduardo", "Emiliano", 
	"Emmanuel", "Enzo", "Elian", "Ernesto", "Felipe", "Fernando", 
	"Francisco", "Gabriel", "Gael", "Gerardo", "Gonzalo", 
	"Hector", "Hugo", "Ignacio", "Isaac", "Javier", 
	"Jesus", "Joaquin", "Jorge", "Jose", "Juan", 
	"Julian", "Leonardo", "Lorenzo", "Lucas", "Luis", 
	"Manuel", "Marcelo", "Marco", "Mario", "Martin", 
	"Mateo", "Miguel", "Nicolas", "Pablo", "Pancracio", "Santiago", "Thiago" , "Vicente"
  ];

const APELLIDOS = [
	"Aguirre", "Alvarez", "Benitez", "Blanco", "Cabrera", 
	"Calderon", "Campos", "Castillo", "Castro", "Chavez", 
	"Contreras", "Cruz", "Cueva", "Delgado", "Diaz", "Dominguez", "Espindola",
	"Fernandez", "Flores", "Fuentes", "Garcia", "Gomez", 
	"Gonzalez", "Gutierrez", "Hernandez", "Herrera", "Juarez", 
	"Ledesma", "Lopez", "Luna", "Martinez", "Medina", 
	"Molina", "Morales", "Muñoz", "Navarro", "Ortega", 
	"Ortiz", "Peralta", "Pereyra", "Perez", "Ramirez", 
	"Ramos", "Rivera", "Rodriguez", "Rojas", "Romero", 
	"Ruiz", "Sanchez", "Silva", "Soto", "Vazquez", "Villalba"
	];

func _ready() -> void:
	equipo = Equipo.new()
	equipo.nombre = "Mi Equipo"
	equipo.calidad = 5
	equipo.reputacion = 100
	equipo.dinero = 10000

func avanzar_dia() -> void:
	diaActual += 1

func contratar_piloto(piloto: Piloto) -> bool: 
	if equipo.dinero >= piloto.salario:
		equipo.dinero -= piloto.salario
		piloto.contratado = true
		piloto.diaPago = diaActual
		equipo.pilotosContratados.append(piloto)
		pilotosDisponibles.erase(piloto)
		return true
	return false

func añadir_piloto(piloto: Piloto) -> void:
	equipo.pilotosContratados.append(piloto)

func añadir_auto(auto:Auto) -> void:
	equipo.autos_comprados.append(auto)

func comprar_auto(auto:Auto) -> bool:
	if equipo.dinero >= auto.precio:
		equipo.dinero -= auto.precio
		equipo.autos_comprados.append(auto)
		return true
	return false

func contratar_mecanico(mecanico: Mecanico) -> bool: 
	if equipo.dinero >= mecanico.salario:
		equipo.dinero -= mecanico.salario
		mecanico.contratado = true
		mecanico.diaPago = diaActual
		equipo.mecanicos_contratados.append(mecanico)
		mecanicos_disponibles.erase(mecanico)
		return true
	return false

func añadir_mecanico(mecanico: Mecanico) -> void:
	equipo.mecanicos_contratados.append(mecanico)

func generar_nombre() -> String:
	var nomTemp = str( NOMBRES.get(randi_range( 0,len(NOMBRES)-1 )  )   )
	return nomTemp
	
func generar_apellido() -> String:
	var apeTemp = str( APELLIDOS.get(randi_range( 0,len(APELLIDOS)-1 )  )   )
	return apeTemp

func generar_piloto():
	var p = Piloto.new()
	var chanNom = randi_range(1,3)
	var chanApe = randi_range(1,3)
	
	if int(chanNom) < 3:
		p.nombre = generar_nombre()
	else:
		p.nombre = generar_nombre() + " " + generar_nombre()
		
	if int(chanApe) < 3:
		p.apellido = generar_apellido()
	else:
		p.apellido = generar_apellido() + " " + generar_apellido()
	
	p.habilidad = randi_range(1, equipo.calidad * ESCALA_HABILIDAD_TIENDA)
	p.experiencia = randi_range(1, 100)
	p.agresividad = randi_range(20, 80)
	p.salario = p.habilidad * SALARIO_POR_HABILIDAD_TIENDA
	p.contratado = true
	p.estado = "DISPONIBLE"
	pilotosDisponibles.append(p)

func generar_piloto_simple():
	var p = Piloto.new()
	var chanNom = randi_range(1,3)
	var chanApe = randi_range(1,3)
	
	if int(chanNom) < 3:
		p.nombre = generar_nombre()
	else:
		p.nombre = generar_nombre() + " " + generar_nombre()
		
	if int(chanApe) < 3:
		p.apellido = generar_apellido()
	else:
		p.apellido = generar_apellido() + " " + generar_apellido()
	
	p.habilidad = randi_range(1, 100)
	p.experiencia = randi_range(1, 100)
	p.agresividad = randi_range(20, 80)
	p.salario = p.habilidad * 1000
	p.contratado = true
	p.estado = "DISPONIBLE"
	return p
	
func generar_mecanico():
	var mecanico = Mecanico.new()
	var chanNom = randi_range(1,3)
	var chanApe = randi_range(1,3)
	
	if int(chanNom) < 3:
		mecanico.nombre = generar_nombre()
	else:
		mecanico.nombre = generar_nombre() + " " + generar_nombre()
		
	if int(chanApe) < 3:
		mecanico.apellido = generar_apellido()
	else:
		mecanico.apellido = generar_apellido() + " " + generar_apellido()
	
	mecanico.habilidad = randi_range(1, 100)
	mecanico.salario = mecanico.habilidad * 500
	mecanico.contratado = true
	return mecanico

func get_dinero(): return equipo.dinero
func get_contratados(): return equipo.pilotosContratados
func get_mecanicos(): return equipo.mecanicos_contratados
func get_piloto_seleccionado(): return equipo.piloto_seleccionado
func get_auto_seleccionado(): return equipo.auto_seleccionado
func get_autos_comprados(): return equipo.autos_comprados

func add_dinero(valor:int): equipo.dinero = equipo.dinero + valor
