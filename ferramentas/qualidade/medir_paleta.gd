extends SceneTree

const Pets := preload("res://mundo/pets.gd")
const ANTERIORES := ["77e42d","aa6639","ff414d","ffdb12","fffbed","ff8916","a261e0","41c1ff","ff94d0","484451"]

func cor_pet(a: Color, tom: Color, suavizar: float) -> Color:
	var verde := minf(a.g-a.b,a.g-a.r+0.19)
	var peso := smoothstep(0.015,0.16,verde)*smoothstep(-0.04,0.05,a.g-a.r+0.04)
	var luz := a.g*0.88+a.r*0.12
	var sombra := Color(tom.r*0.22,tom.g*0.15,tom.b*0.29)
	var cor := sombra.lerp(tom,smoothstep(0.14,0.89,luz))
	cor *= smoothstep(-0.04,0.32,luz)
	cor = cor.lerp(Color(1.,0.97,0.91),smoothstep(0.87,1.,luz)*0.44)
	cor = cor.lerp(Color.WHITE,smoothstep(0.12,0.99,a.b)*0.85)
	return a.lerp(a.lerp(cor,peso),1.0-suavizar)

func _initialize() -> void:
	var imagem := Image.load_from_file("res://arte/slimes.png")
	var totais := PackedInt32Array()
	totais.resize(101)
	totais.fill(0)
	var vivos := 0
	for y in range(0,imagem.get_height(),8):
		for x in range(0,imagem.get_width(),8):
			var a := imagem.get_pixel(x,y)
			if a.a < 0.5:
				continue
			vivos += 1
			for i in Pets.CORES.size():
				var antiga := cor_pet(a,Color(ANTERIORES[i]),1.0)
				if antiga.s > 0.75 and antiga.v > 0.75:
					totais[0] += 1
				var nova := cor_pet(a,Color(Pets.CORES[i]),0.0)
				if nova.s > 0.75 and nova.v > 0.75:
					totais[100] += 1
				for percentual in range(1,100):
					var final := antiga.lerp(nova,float(percentual)/100.0)
					if final.s > 0.75 and final.v > 0.75:
						totais[percentual] += 1
	print("PALETA original ", snappedf(100.*totais[0]/maxi(1,vivos*Pets.CORES.size()),0.1), "% vibrantes")
	var melhor := 0
	for percentual in range(1,101):
		var parte := 100.0*totais[percentual]/maxi(1,vivos*Pets.CORES.size())
		if parte <= 3.0:
			melhor = percentual
			print("PALETA suavizacao ", 100-percentual, "% de cores da referencia ", snappedf(parte,0.1), "% vibrantes")
	print("PALETA atual ", snappedf(100.*totais[100]/maxi(1,vivos*Pets.CORES.size()),0.1), "% vibrantes")
	quit()
