extends Control

signal amistad
signal salida
signal pulso
signal maullar

enum Fase { TRANSICION, ATRAER, ESPERAR, MANO, CERCA, CARICIA, FIN }
var fase := Fase.TRANSICION
var gato: Dictionary
var textos: Dictionary
var tiempo := 0.0
var espera := 0.0
var quietud := 0.0
var cercania := 0.0
var meta := 0.0
var lanzar: Tween
var mano: Button
var gesto := ManoJardin.new()
var extension := 0.0
var recorrido := 0.0
var compas := 0.0
var oliendo := false
var inicio_sentarse := Vector2.ZERO
var sentarse := 1.0
var pasos: Array[AtlasTexture] = []
var hocico: Vector2
@onready var palma: TextureRect = $Claro/Palma
var estimulo := ""
var edad_estimulo := 3.0
var preferido := false
# Coordenadas de las bases de cuatro macizos dentro del espacio de juego.
const BASES := [Vector2(0.14, 0.86), Vector2(0.35, 0.59), Vector2(0.66, 0.86), Vector2(0.85, 0.60)]
@onready var hierba: ShaderMaterial = $Claro/PrimerPlano.material as ShaderMaterial
var refugio := 0
var siguiente := 0
var avance_ruta := 0.0
var espera_oculto := 0.8
var partida: Vector2
var comienzo_caricia := 0.0
@onready var claro: Control = $Claro
@onready var cortina: Control = $Cortina
@onready var retrato: TextureRect = %Retrato
@onready var acciones: HBoxContainer = %Acciones

func empezar(info: Dictionary, ui: Dictionary) -> void:
	gato = info
	textos = ui
	retrato.gui_input.connect(_tocar_gato)
	retrato.texture = load(str(gato.imagen)) as Texture2D
	gesto.preparar(retrato, gato)
	var hoja := load(str(gato.pasos)) as Texture2D
	for indice in 5:
		var cuadro := AtlasTexture.new()
		cuadro.atlas = hoja
		cuadro.region = Rect2(indice * 48, 0, 48, 48)
		pasos.append(cuadro)
	hocico = Vector2(gato.hocico_perfil[0], gato.hocico_perfil[1]) / 48.0
	%Nombre.text = gato.nombre
	%Medidor.hide()
	%Retirarse.text = textos.salir
	%Retirarse.pressed.connect(_salir)
	claro.hide()
	refugio = randi() % BASES.size()
	siguiente = refugio
	var paso := create_tween()
	paso.tween_property(cortina, "cierre", 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	paso.tween_callback($Mirada.show)
	paso.tween_property(cortina, "cierre", 0.0, 0.36)
	paso.tween_property($Mirada, "avance", $Mirada.DURACION, $Mirada.DURACION)
	paso.tween_callback(_revelar)
	paso.tween_callback(_elegir)

func _revelar() -> void:
	$Mirada.hide()
	claro.show()
	%Mensaje.text = gato.pista
	_estado(0)
	maullar.emit()

func _boton(etiqueta: String, tarea: Callable) -> Button:
	var boton := Button.new()
	boton.custom_minimum_size = Vector2(148, 50)
	boton.text = etiqueta
	acciones.add_child(boton)
	if tarea.is_valid():
		boton.pressed.connect(tarea)
	return boton

func _limpiar() -> void:
	if mano != null:
		mano.hide()
		mano.queue_free()
		mano = null
	for hijo: Node in acciones.get_children():
		acciones.remove_child(hijo)
		hijo.queue_free()

func _estado(paso: int) -> void:
	%Confianza.text = str(textos.progreso) % [paso, 3]

func _elegir() -> void:
	cortina.hide()
	fase = Fase.ATRAER
	for opcion: String in textos.cebos:
		var boton := _boton(textos.cebos[opcion], _ofrecer.bind(opcion))
		if acciones.get_child_count() == 1:
			boton.grab_focus()

func _ofrecer(opcion: String) -> void:
	if fase != Fase.ATRAER:
		return
	pulso.emit()
	var cebo: Control = %Senuelo
	cebo.set("tipo", opcion)
	cebo.queue_redraw()
	cebo.show()
	if lanzar != null:
		lanzar.kill()
	estimulo = opcion
	edad_estimulo = 0.0
	preferido = opcion == gato.preferencia
	var suelo := $Claro/Panel.position.y as float
	var inicio := Vector2(size.x * 0.75, suelo - 28)
	var fin := Vector2(size.x * 0.78, suelo * 0.83)
	lanzar = create_tween()
	lanzar.tween_method(func(t: float) -> void:
		var giro := sin(t * PI)
		cebo.position = (inicio.lerp(fin, t) - Vector2(0, giro * 44)).round()
		cebo.rotation = giro * (0.7 if opcion == "hoja" else -0.35), 0.0, 1.0, 0.38)
	if opcion != gato.preferencia:
		%Mensaje.text = str(textos.otro) % gato.pista
		return
	_limpiar()
	meta = 0.40
	fase = Fase.ESPERAR
	partida = retrato.position + Vector2(retrato.size.x / 2.0, retrato.size.y)
	espera = float(gato.espera)
	%Mensaje.text = gato.reaccion
	_estado(1)
	%Retirarse.grab_focus()

func _ofrecer_mano() -> void:
	fase = Fase.MANO
	%Senuelo.hide()
	%Medidor.show()
	%Mensaje.text = textos.mano
	mano = _boton(textos.tender, Callable())
	mano.grab_focus()
	mano.button_down.connect(_iniciar_contacto)
	mano.button_up.connect(_soltar)

func _iniciar_contacto() -> void:
	quietud = 0.0
	oliendo = false
	%Mensaje.text = textos.acercandose

func _soltar() -> void:
	if fase == Fase.MANO:
		quietud = 0.0
		oliendo = false
		meta = 0.40
		%Mensaje.text = textos.reintentar

func _process(delta: float) -> void:
	tiempo += delta
	if not claro.visible:
		return
	edad_estimulo += delta
	cercania = move_toward(cercania, meta, delta * 0.5)
	var suelo: float = $Claro/Panel.position.y
	var campo := Vector2(size.x, suelo)
	var lado := minf(suelo * lerpf(0.58, 1.03, cercania), size.x * 0.43)
	retrato.size = Vector2.ONE * lado
	$Claro/Paisaje.size = campo
	$Claro/PrimerPlano.size = campo
	var centro := campo * Vector2(0.64, 0.97)
	var sosteniendo := fase == Fase.MANO and mano != null and mano.button_pressed
	match fase:
		Fase.ATRAER:
			_recorrer_pasto(delta, campo, lado)
		Fase.ESPERAR:
			var avance := smoothstep(0, 0.4, cercania)
			var llegada := campo * Vector2(0.78, 0.94)
			var actual := partida.lerp(llegada, avance)
			_animar_gato(actual, lado)
			retrato.flip_h = llegada.x < partida.x
			if avance < 1.0:
				compas += delta * 7
				retrato.texture = pasos[int(compas) % 3]
			else:
				retrato.texture = pasos[1]
				retrato.flip_h = true
		Fase.MANO:
			_animar_acercamiento(delta, sosteniendo, suelo)
		_:
			_animar_gato(centro, lado)
			if sentarse < 1.0:
				sentarse = minf(1.0, sentarse + delta * 3.0)
				retrato.position = inicio_sentarse.lerp(retrato.position, smoothstep(0, 1, sentarse)).round()
				extension = move_toward(extension, 0.0, delta * 3.0)
				_colocar_brazo(suelo)
	# La raíz y los pies se comparan en el mismo espacio normalizado del terreno.
	var en_campo := fase == Fase.ATRAER or fase == Fase.ESPERAR
	var pie := (retrato.position.y + retrato.size.y * 0.93) / suelo
	hierba.set_shader_parameter("pie", pie if en_campo else 1.1)
	if fase == Fase.ESPERAR:
		espera -= delta
		if espera <= 0.0:
			_ofrecer_mano()
	elif fase == Fase.MANO and oliendo and sosteniendo:
		quietud += delta
		%Medidor.value = minf(quietud / 1.2, 1.0)
		if quietud >= 1.2:
			_acercar()
	elif fase == Fase.MANO:
		%Medidor.value = 0.0

func _recorrer_pasto(delta: float, campo: Vector2, lado: float) -> void:
	var origen: Vector2 = BASES[refugio] * campo
	if refugio == siguiente:
		espera_oculto -= delta
		if espera_oculto <= 0:
			siguiente = (refugio + randi_range(1, BASES.size() - 1)) % BASES.size()
			avance_ruta = 0.0
	var destino: Vector2 = BASES[siguiente] * campo
	var corre := siguiente != refugio
	if corre:
		avance_ruta = move_toward(avance_ruta, 1.0, delta * campo.x * 0.36 / maxf(origen.distance_to(destino), 1))
		compas += delta * 7.0
		retrato.texture = pasos[int(compas) % 3]
		retrato.flip_h = destino.x < origen.x
	else:
		retrato.texture = gesto.normal
		retrato.flip_h = false
	var pie := origen.lerp(destino, smoothstep(0.0, 1.0, avance_ruta))
	pie.y += sin(PI * avance_ruta) * campo.y * 0.12
	_animar_gato(pie, lado)
	if corre and avance_ruta >= 1.0:
		refugio = siguiente
		espera_oculto = randf_range(1.1, 1.9)
		avance_ruta = 0.0

func _colocar_brazo(suelo: float) -> Vector2:
	# Los dedos suben desde abajo. La manga continúa tras el borde del panel.
	var alto := suelo * 0.65
	palma.size = Vector2(alto * 2.0 / 3.0, alto)
	var fin := Vector2(size.x * 0.50 - palma.size.x * 0.23, suelo * 0.54)
	var inicio := Vector2(fin.x - palma.size.x * 0.24, suelo + 2.0)
	palma.position = inicio.lerp(fin, smoothstep(0.0, 1.0, extension)).round()
	palma.visible = extension > 0.0
	return fin + palma.size * Vector2(0.94, 0.09)

func _animar_acercamiento(delta: float, sostiene: bool, suelo: float) -> void:
	extension = move_toward(extension, 1.0 if sostiene else 0.0, delta * 2.5)
	var contacto := _colocar_brazo(suelo)
	var anterior := recorrido
	recorrido = move_toward(recorrido, 1.0 if sostiene else 0.0, delta / 1.15)
	var t := smoothstep(0, 1, recorrido)
	var limite_x := (size.x - contacto.x - 10.0) / hocico.x
	var limite_y := minf((contacto.y - 8.0) / hocico.y, (suelo - contacto.y - 6.0) / (1.0 - hocico.y))
	var lado_final := minf(suelo * 1.05, minf(limite_x, limite_y))
	var lado := lerpf(minf(suelo * 0.76, size.x * 0.43), lado_final, t)
	retrato.size = Vector2.ONE * lado
	compas += absf(recorrido - anterior) * 8.0
	retrato.rotation = 0.0
	retrato.scale = Vector2.ONE
	retrato.flip_h = sostiene or recorrido == 0.0
	var inicio := Vector2(size.x * 0.78 - lado * 0.5, suelo * 0.94 - lado)
	var nariz_izquierda := Vector2(1.0 - hocico.x, hocico.y)
	var destino := contacto - nariz_izquierda * lado + Vector2(2, 0)
	var punto := inicio.lerp(destino, t)
	if recorrido == 1.0 and sostiene:
		if not oliendo:
			oliendo = true
			%Mensaje.text = textos.olfatear
		var respira := sin(quietud * TAU * 2.2)
		retrato.texture = pasos[3 if respira >= 0.0 else 4]
		punto.x += respira * 1.5
	elif recorrido != anterior:
		retrato.texture = pasos[int(compas) % 3]
		punto.y -= absf(sin(compas * PI)) * 2
	else:
		retrato.texture = pasos[1]
	retrato.position = punto.round()

func _animar_gato(centro: Vector2, lado: float) -> void:
	var angulo := 0.0
	var altura := 1.0
	var ajuste := Vector2(0, sin(tiempo * 2.4) * 1.4)
	var reaccion := 0.0
	if edad_estimulo > 0.22 and edad_estimulo < 1.50:
		reaccion = sin(PI * (edad_estimulo - 0.22) / 1.28)
	var pulso_corto := absf(sin(edad_estimulo * 8.5)) * reaccion
	match estimulo:
		"hoja":
			# Se estira y ladea la cabeza siguiendo el crujido.
			angulo = reaccion * sin(edad_estimulo * 5) * 0.13
			altura += reaccion * 0.09
		"premio":
			# Dos pequeños cabeceos al probar el premio.
			angulo = pulso_corto * 0.14
			altura -= pulso_corto * 0.11
			ajuste += Vector2(8, 4) * pulso_corto
		"cinta":
			# Se agazapa y salta hacia el extremo de la cinta.
			altura -= reaccion * 0.07
			ajuste += Vector2(9, -18) * pulso_corto
			angulo = -0.07 * pulso_corto
	if not preferido:
		ajuste.x -= reaccion * 7
	if fase == Fase.CARICIA:
		var roce := sin((tiempo - comienzo_caricia) * 7.0)
		angulo += 0.055 * roce
		altura -= 0.025 * absf(roce)
	retrato.pivot_offset = Vector2(lado * 0.5, lado * 0.94)
	retrato.rotation = angulo
	retrato.scale = Vector2(1.0 / sqrt(altura), altura)
	retrato.position = (centro - Vector2(lado / 2, lado) + ajuste).round()

func _acercar() -> void:
	inicio_sentarse = retrato.position
	sentarse = 0.0
	fase = Fase.CERCA
	retrato.texture = gesto.normal
	retrato.flip_h = false
	retrato.mouse_filter = Control.MOUSE_FILTER_STOP
	_limpiar()
	meta = 1.0
	_estado(2)
	%Medidor.value = 1
	%Mensaje.text = gato.contacto
	_boton(textos.acariciar, _ganar).grab_focus()
	maullar.emit()

func _ganar() -> void:
	if fase != Fase.CERCA:
		return
	fase = Fase.CARICIA
	comienzo_caricia = tiempo
	_estado(3)
	_limpiar()
	%Retirarse.disabled = true
	%Mensaje.text = textos.mimo
	pulso.emit()
	gesto.acariciar(_terminar_caricia)

func _terminar_caricia() -> void:
	if fase == Fase.CARICIA:
		fase = Fase.FIN
		amistad.emit()

func _salir() -> void:
	if fase in [Fase.TRANSICION, Fase.CARICIA, Fase.FIN]:
		return
	fase = Fase.FIN
	pulso.emit()
	salida.emit()

func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_salir()


func reintentar_guardado(mensaje: String) -> void:
	fase = Fase.CERCA
	%Retirarse.disabled = false
	_boton(textos.acariciar, _ganar).grab_focus()
	%Mensaje.text = mensaje

func _tocar_gato(evento: InputEvent) -> void:
	if fase == Fase.CERCA and evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and evento.pressed:
		retrato.accept_event()
		_ganar()
