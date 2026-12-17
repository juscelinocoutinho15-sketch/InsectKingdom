extends Node2D
## Contornos em pixels da referência. A origem local é a base da bancada.
const FOTO := preload("res://arte/balcao_petshop.jpeg")
const BASE := Vector2(815,236)

func _peca(pontos: PackedVector2Array) -> void:
	var uv := PackedVector2Array()
	for p in pontos:
		uv.append(p/FOTO.get_size())
	draw_polygon(pontos,PackedColorArray([Color.WHITE]),uv,FOTO)

func _draw() -> void:
	draw_set_transform(-BASE)
	# Sombra de contato acompanha os pés e a caixa.
	draw_rect(Rect2(697,225,241,14),Color("180d2380"))
	draw_rect(Rect2(895,240,69,12),Color("180d2360"))
	# Os fios e as bandeirinhas deixam a parede do laboratório à vista.
	_peca([Vector2(583,41),Vector2(612,47),Vector2(640,49),Vector2(676,46),Vector2(705,36),Vector2(733,20),Vector2(753,0),Vector2(759,0),Vector2(735,23),Vector2(732,55),Vector2(705,39),Vector2(700,70),Vector2(678,50),Vector2(667,78),Vector2(648,53),Vector2(585,44)])
	_peca([Vector2(876,0),Vector2(882,0),Vector2(904,21),Vector2(929,35),Vector2(962,45),Vector2(1006,50),Vector2(1006,54),Vector2(982,53),Vector2(965,78),Vector2(953,48),Vector2(931,70),Vector2(926,39),Vector2(900,55),Vector2(898,22)])
	for p in [Vector2(633,64),Vector2(749,21),Vector2(883,21),Vector2(999,64)]:
		draw_line(p-Vector2(0,14),p,Color("7d5038"),2,true)
		for j in 5:
			draw_circle(p,10+j*4,Color("ffc26219"),true,-1,true)
		draw_circle(p,6,Color("fff2ae"),true,-1,true)
	_peca([Vector2(769,0),Vector2(779,0),Vector2(779,36),Vector2(795,24),Vector2(811,20),Vector2(828,21),Vector2(848,35),Vector2(852,35),Vector2(852,0),Vector2(863,0),Vector2(863,36),Vector2(878,45),Vector2(879,80),Vector2(869,89),Vector2(849,89),Vector2(831,100),Vector2(799,100),Vector2(784,89),Vector2(762,89),Vector2(753,80),Vector2(753,46),Vector2(769,36)])
	_peca([Vector2(697,176),Vector2(701,135),Vector2(713,129),Vector2(715,105),Vector2(721,101),Vector2(765,92),Vector2(773,96),Vector2(782,129),Vector2(796,129),Vector2(796,115),Vector2(802,108),Vector2(798,100),Vector2(809,95),Vector2(830,96),Vector2(835,102),Vector2(831,108),Vector2(837,116),Vector2(838,129),Vector2(846,129),Vector2(848,111),Vector2(855,106),Vector2(863,111),Vector2(865,130),Vector2(872,130),Vector2(872,96),Vector2(881,94),Vector2(919,101),Vector2(921,131),Vector2(930,133),Vector2(934,181),Vector2(926,186),Vector2(923,231),Vector2(744,233),Vector2(740,237),Vector2(713,237),Vector2(703,228),Vector2(709,186)])
	_peca([Vector2(888,225),Vector2(895,211),Vector2(902,209),Vector2(895,194),Vector2(906,191),Vector2(912,204),Vector2(918,197),Vector2(912,182),Vector2(925,181),Vector2(930,195),Vector2(934,183),Vector2(960,193),Vector2(964,211),Vector2(973,222),Vector2(966,227),Vector2(966,243),Vector2(934,259),Vector2(895,245),Vector2(895,228)])
