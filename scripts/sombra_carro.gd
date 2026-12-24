class_name SombraCarro
extends Resource
## (24/12) malhas simplificadas só pra SOMBRA do carro (feitas por ferramentas/sombra_carros.py): "corpo" e cada peça que
## abre ("PFL", "PCA"...). Seguram a luz dos dois lados: o sol não vaza por lataria de uma face só.
@export var malhas: Dictionary = {}               # "corpo", "PFL"... -> ArrayMesh
