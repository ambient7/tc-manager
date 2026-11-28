extends Control

const BotonSeleccionPista = preload("uid://b46dngp2fvv3n")

@onready var label_pista_seleccionada: Label = $LabelPistaSeleccionada
@onready var pistas_container: VBoxContainer = $ScrollContainer/PistasContainer
@onready var spin_premio: SpinBox = $SpinPremio
@onready var but_cancelar: Button = $ButCancelar
@onready var but_comenzar: Button = $ButComenzar


var premio: int

var pista_seleccionada: PistaBase

var pistas_todas: Array[PistaBase]

signal carrera_elegida(pistaselec,premioselec)


func _ready() -> void:
	_cargar_pistas_todas()
	_importar_pistas()

func _importar_pistas():
	for p in pistas_todas:
		var button = Button.new()
		button.text = p.nombre_pista
		button.custom_minimum_size = Vector2(0,32)
		button.size_flags_horizontal = Control.SIZE_FILL
		button.set_script(BotonSeleccionPista)
		button.pista = p
		button.pressed.connect(_seleccionar_pista.bind(button.pista))
		pistas_container.add_child(button)
		


func _seleccionar_pista(pistabut):
	
	but_comenzar.disabled = false
	pista_seleccionada = pistabut
	label_pista_seleccionada.text = pista_seleccionada.nombre_pista

func _cargar_pistas_todas():
	var path = "res://resources/pistas/"
	
	# Open the directory
	var dir = DirAccess.open(path)
	if not dir:
		push_error("Failed to open directory: " + path)
		return

	# Begin scanning the directory contents
	dir.list_dir_begin()
	var file_name = dir.get_next()

	while file_name != "":
		# Ensure it's a file, not a directory or a hidden file
		if not dir.current_is_dir() and not file_name.begins_with("."):
			# Crucial export fix: skip .import files and load the original file name
			# En el juego exportado las escenas aparecen como ".tscn.remap": se quita el sufijo
			if not file_name.ends_with(".import"):
				var full_path = path.path_join(file_name.trim_suffix(".remap"))
				var resource = load(full_path)
				
				if resource:
					var instance = resource.instantiate()
					pistas_todas.append(instance)
					
					
		file_name = dir.get_next()
		
	dir.list_dir_end()
	


func _on_but_comenzar_pressed() -> void:
	premio = spin_premio.value
	carrera_elegida.emit(pista_seleccionada,premio)
	queue_free()


func _on_but_cancelar_pressed() -> void:
	queue_free()
