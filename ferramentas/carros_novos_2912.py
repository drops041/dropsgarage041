"""CARROS NOVOS (29/12/2026) — receita de cada carro que entrou nesse dia: tira o que é marca/placa/roda velha, dá nome e
acabamento pros materiais e chama o importador. Os originais ficam fora do projeto (são do Sketchfab, CC BY 4.0).
Uso: python3 ferramentas/carros_novos_2912.py PASTA_DOS_ORIGINAIS [id ...]
"""
import os
import re
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from glb_io import GLB  # noqa: E402
from separar_portas import componentes, add_acc  # noqa: E402

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PRETO = (0.022, 0.022, 0.024)
PLAST = (0.035, 0.035, 0.038)
ESC = (0.06, 0.06, 0.065)
CINZA = (0.16, 0.16, 0.165)
CLARINHO = (0.42, 0.41, 0.39)
METAL = (0.55, 0.55, 0.57)
S = "sem"   # tira a textura
# material do original: (nome novo, cor ou None = a do original, metal, aspereza[, "sem" textura])
CARROS = {
    "xr3": dict(arq="1986_ford_escort_xr3.glb", nome="Escolta XR", caixa=True, preco=22000,
        apaga=[("vazio", (-0.7, 0.7, -1.85), (0.7, 1.07, 0.78))],
        enxerto=[("voyage", "INTERIOR__(plastico|direcao|estofado|relogios|som_original)|Materiais", (-0.83, 0.24, -1.5), (0.81, 1.03, 1.08), (0.92, 0.97, 0.97), (0.01, -0.035, -0.1))],
        motor=dict(cv=86, kgfm=13.0, giro_cv=5600, giro_torque=4000, corte=6300, tipo="aspirado", peso=930),
        padrao=dict(cor="#c81e14", acabamento="brilho", placa="ESCOLTA", roda="turbina", aro=17),
        sub="hatch anos 80 · suspensão a ar", comp=4.06,
        tira=["XR3_lettering", "ezo_plate"], mat={
            "XR3_wheel": ("ARO__velho", None, 1, 0.3), "XR3_tire": ("PNEU__velho", None, 0, 0.8),
            "material": ("PAINT__lataria", None, 0, 0.4, S), "XR3_metal": ("CROMO__pecas", (0.7, 0.7, 0.72), 1, 0.2),
            "XR3_plastic": ("preto_fosco", PLAST, 0, 0.55), "VOID": ("vazio", (0.01, 0.01, 0.01), 0, 1),
            "Body_matteblack": ("preto_acetinado", PRETO, 0, 0.4), "XR3_chrome": ("CROMO__antena", None, 1, 0.15),
            "GLASS_shader_headlight": ("LENTE__frente", None, 0, 0.05), "GLASS_shader_normals": ("RE__tras", None, 0, 0.1),
            "GLASS_orange": ("PISCA__cantos", None, 0, 0.1), "GLASS_red": ("TAIL__tras", (0.5, 0.02, 0.03), 0, 0.1)}),
    "chevette": dict(arq="chevrolet_chevette_sl_76.glb", nome="Tubarão",
        fendas=[(1, 1, (-0.25, 0.755), (-0.04, 0.77), 12, 0.055, 0.009), (1, 1, (0.02, 0.77), (0.23, 0.755), 12, 0.055, 0.009),
                (0, -1, (0.965, -1.30), (1.07, -1.235), 4, 0.10, 0.012), (0, 1, (0.965, -1.30), (1.07, -1.235), 4, 0.10, 0.012)], forrar=[(("PCA", "PTR"), "PAINT", 0.012, False)], fundo=[(-2.05, -0.95, 0.44, 0.68, 0.45, 0.62)], pula=["vidros_portas.py"],
        capo=((-0.67, 0.66, 0.6), (0.66, 0.94, 1.86)), tampa=((-0.68, 0.67, -2.23), (0.66, 0.94, -1.53)),
        preco=14000,
        motor=dict(cv=69, kgfm=9.8, giro_cv=5800, giro_torque=3200, corte=6200, tipo="aspirado", peso=870),
        padrao=dict(cor="#2f7fd6", acabamento="brilho", placa="TUBARAO", roda="rei", aro=15),
        sub="sedã 2 portas anos 70 · suspensão a ar", comp=4.12,
        partes=[("preto_vinil", (-0.4, 0.86, 0.6), (0.4, 0.96, 0.85), 0, "PAINT__lataria__liso"), ("preto_vinil", (-0.75, 0.92, -1.45), (-0.6, 1.12, -1.12), 0, "PAINT__lataria__liso"),
                ("preto_vinil", (0.6, 0.92, -1.45), (0.75, 1.12, -1.12), 0, "PAINT__lataria__liso"), ("externas", (-0.75, 0.55, 1.71), (0.75, 0.77, 1.79), 95, "LUZ_head__farol"), ("externas", (-0.7, 0.4, 1.69), (0.7, 0.47, 1.76), 157, "PISCA__cantos"),
                ("externas", (-0.7, 0.57, -2.2), (0.7, 0.7, -2.14), 316, "TAIL__tras")],
        tira=["LogoChevette"], tex_pinta={"ChevetteMaterialLataria": ("preto_vinil", 0.35)}, mat={
            "Pneu": ("PNEU__velho", None, 0, 0.8), "Rodas": ("ARO__velho", None, 1, 0.3),
            "ChevetteMaterialLataria": ("PAINT__lataria", (1, 1, 1), 0, 0.4),
            "PeasVariadasExternas": ("CROMO__externas", None, 1, 0.18), "Vidros": ("GLASS__vidros", (0.1, 0.1, 0.1, 0.4), 0, 0.05),
            "CarpetEAssoalho": ("INTERIOR__assoalho", None, 0, 0.9), "Bancos": ("INTERIOR__estofado", None, 0, 0.85),
            "PainelEacessorios": ("INTERIOR__painel", None, 0, 0.6), "PecasInternas111": ("INTERIOR__relogios", None, 0, 0.6)}),
    "uno": dict(arq="fiat_uno_2001.glb", nome="Escadinha", forro_lado=[(-1.5, -0.46, 0.3, 0.96, 0.05)], lentes=[("LUZ_head__farol", "farol_pisca")], ripas=[(0.35, 0.525, 0.665, 1.858, 5)], forrar=[(("PCA", "PTR"), "PAINT", 0.012, False), (("PFL", "PFR"), "PAINT", 0.05, True)], fundo=[(-1.6, -0.75, 0.5, 0.74, 0.3, 0.62), (-0.75, 0.75, 0.74, 0.74, 0.28, 0.32, 0.74)], pula=["vidros_portas.py", "forros.py"],
        enxerto=[("f147", "INTERIOR__(preto|detalhe|verde)", (-0.68, 0.28, -1.5), (0.68, 1.13, 0.93), (1.02, 1.03, 1.0), (0, 0.03, 0.1))],
        capo=((-0.75, 0.66, 0.7), (0.75, 0.98, 1.88)), tampa=((-0.72, 0.57, -1.76), (0.72, 1.43, -1.2)),
        preco=11000,
        motor=dict(cv=58, kgfm=8.9, giro_cv=6000, giro_torque=3000, corte=6300, tipo="aspirado", peso=830),
        padrao=dict(cor="#e8e8ea", acabamento="brilho", placa="ESCADA1", roda="vulcao", aro=16),
        sub="hatch quadradinho anos 2000 · suspensão a ar", comp=3.69,
        partes=[("LUZ_head", (-1, 0, -3), (1, 2, 0), 0, "TAIL__tras")], tex_pinta={"Material.004": ("preto_borracha", 0.45)}, mat={
            "Wheel": ("PNEU__velho", None, 0, 0.8), "Material.004": ("PAINT__lataria", (1, 1, 1), 0, 0.4),
            "Material.002": ("LUZ_head__farol", None, 0, 0.15), "Material.006": ("GLASS__vidros", (0.02, 0.02, 0.02, 0.92), 0, 0.03)}),
    "f147": dict(arq="fiat_147.glb", nome="Cachacinha", forrar=[(("PCA", "PTR"), "PAINT", 0.012, False)], lentes=[("LUZ_head__farol", "farol"), ("TAIL__tras", "lanterna")],
        capo=((-0.75, 0.7, 0.77), (0.75, 0.93, 1.72)), tampa=None,
        preco=10000,
        motor=dict(cv=61, kgfm=9.9, giro_cv=5400, giro_torque=3000, corte=6000, tipo="aspirado", peso=790),
        padrao=dict(cor="#d8a13a", acabamento="brilho", placa="PINGA47", roda="magn", aro=14),
        sub="hatch anos 70 · suspensão a ar", comp=3.63,
        mat={
            "tyres": ("PNEU__velho", None, 0, 0.8), "Black": ("INTERIOR__preto", (0.03, 0.03, 0.032), 0, 0.6), "Masck": ("preto_grade", PRETO, 0, 0.4),
            "Silver": ("CROMO__parachoque", (0.62, 0.62, 0.64), 1, 0.14), "Body": ("PAINT__lataria", None, 0, 0.4),
            "material": ("TAIL__tras", (0.55, 0.02, 0.02), 0, 0.12), "orange": ("PISCA__cantos", None, 0, 0.12),
            "white": ("LUZ_head__farol", (0.92, 0.92, 0.92), 0, 0.1), "borda": ("preto_borda", PRETO, 0, 0.5),
            "material_0": ("INTERIOR__detalhe", (0.05, 0.05, 0.052), 0, 0.6), "Glass": ("GLASS__vidros", (0.1, 0.11, 0.1, 0.4), 0, 0.03),
            "green": ("INTERIOR__verde", None, 0, 0.6), "int_teto": ("INTERIOR__forro_teto", (0.45, 0.38, 0.3), 0, 0.9)}),
    "e36": dict(arq="bmw_e36_m3.glb", placa=[(0.64, 0.79, 0.66, 0.845, 0.9)], capo_rx="PAINT", nome="B,emi 36", forro_lado=[(-1.35, -0.6, 0.3, 0.9, 0.06), (0.67, 0.95, 0.3, 0.86, 0.06)], apaga=[("INTERIOR__interior", (-0.9, 0.2, -1.2), (0.9, 1.15, 1.0))],
        enxerto=[("civic98", "INTERIOR__preto", (-0.755, 0.15, -1.45), (0.755, 0.93, 0.89), (0.95, 0.96, 0.97), (0, 0.0, -0.05), True, [((0.665, 0.78, 0.52), (1, 1, 1)), ((-1, 0.865, 0.82), (1, 1, 1)), ((0.7, 0.6, 0.62), (1, 1, 1))]), ("civic98", "INTERIOR__preto", (-0.6, 0.93, -1.2), (0.6, 1.24, 0.6), (0.95, 0.96, 0.97), (0, 0.0, -0.05), True)], ajuste=dict(W=1.63), forrar=[(("PCA", "PTR"), "PAINT", 0.012, False), (("PFL", "PFR"), "PAINT", 0.03, True)], cartao=[(".", "INTERIOR", 0.6, 0.0, 0.9, -0.45, 0.33), (".", "INTERIOR", 0.67, 0.0, 0.9, 0.33, 0.66), (".", "GLASS", 0.5, 0.035, 1.3)],
        partes=[("preto_frestas", (-0.86, 0.24, -1.82), (0.86, 1.11, 0.99), 0, "INTERIOR__interior")],
        capo=((-0.73, 0.62, 0.62), (0.73, 0.89, 2.0)), tampa=None,
        preco=160000,
        motor=dict(cv=286, kgfm=32.6, giro_cv=7000, giro_torque=3600, corte=7200, tipo="aspirado", peso=1460),
        padrao=dict(cor="#d9dadd", acabamento="metal", placa="BEMI036", roda="tranca16", aro=18),
        sub="cupê anos 90 · suspensão a ar", comp=4.43,
        tira=["Scene", "LicencePlate"], mat={
            "MainColor.001": ("ARO__velho", None, 1, 0.3), "SeconadryColor.001": ("ARO__velho2", None, 1, 0.3),
            "Textures.001": ("ARO__freio", None, 1, 0.3), "Tire.001": ("PNEU__velho", None, 0, 0.8),
            "Plastic": ("preto_plastico", PLAST, 0, 0.5), "CarPaint": ("PAINT__lataria", (1, 1, 1), 0, 0.4),
            "Cover": ("preto_frestas", (0.012, 0.012, 0.012), 0, 0.9), "Exhaust": ("CROMO__escape", None, 1, 0.2),
            "RearLights": ("TAIL__tras", None, 0, 0.2), "HeadLights": ("LUZ_head__farol", None, 0, 0.1),
            "Light": ("LUZ_head__foco", None, 0, 0.3), "Windows": ("GLASS__vidros", (0.02, 0.02, 0.02, 0.8), 0, 0.03),
            "Mirror": ("CROMO__espelhos", None, 1, 0.05)}),
    "civic98": dict(arq="honda_civic_type_r_-98_free_asset.glb", nome="Cívico", capo_rx="PAINT", forrar=[(("PCA", "PTR"), "PAINT", 0.012, False)], lentes=[("TAIL__tras", "lanterna")],
        capo=((-0.72, 0.58, 0.87), (0.73, 0.88, 2.06)), tampa=None,
        preco=48000,
        motor=dict(cv=160, kgfm=15.6, giro_cv=7600, giro_torque=7000, corte=8200, tipo="aspirado", peso=1070),
        padrao=dict(cor="#f2f2f0", acabamento="brilho", placa="CIVICO8", roda="samurai", aro=17),
        sub="hatch anos 90 · suspensão a ar", comp=4.18,
        
        partes=[("GLASS__vidros", (-1, 0.45, 1.3), (1, 0.78, 2.3), 0, "LENTE__frente"), ("CROMO__refletores", (-0.8, 0.5, 1.6), (0.8, 0.75, 2.05), 0, "REFLETOR__farol")],
        emblemas=[("CROMO|INTERIOR", (-0.06, 0.62, 1.97), (0.07, 0.68, 2.1)), ("CROMO|INTERIOR", (-0.06, 0.88, -1.95), (0.07, 0.97, -1.85)),
                  ("CROMO|INTERIOR", (-0.58, 0.65, -1.93), (-0.34, 0.73, -1.86)), ("INTERIOR|PAINT", (-0.24, 0.7, -1.92), (0.25, 0.83, -1.85)),
                  ("CROMO|INTERIOR", (-0.9, 0.38, -0.95), (-0.8, 0.48, -0.68)), ("CROMO|INTERIOR", (0.8, 0.38, -0.95), (0.9, 0.48, -0.68))], mat={
            "Tire_MAT": ("PNEU__velho", None, 0, 0.8),
            "Black_MAT": ("INTERIOR__preto", (0.03, 0.03, 0.032), 0, 0.6), "Silver_MAT": ("CROMO__pecas", None, 1, 0.2),
            "Body_MAT": ("PAINT__lataria", (1, 1, 1), 0, 0.4, S), "Glass_MAT": ("GLASS__vidros", (0.1, 0.11, 0.12, 0.4), 0, 0.03),
            "Glass_02_MAT": ("TAIL__tras", (0.55, 0.03, 0.02), 0, 0.12), "Mirror_MAT": ("CROMO__refletores", None, 1, 0.05)}),
    "golg4": dict(arq="2008_volkswagen_gol_g4_trend.glb", nome="G4", lentes=[("TAIL__tras", "lanterna"), ("TAIL__tras_redonda", "lanterna")],
        preco=18000,
        motor=dict(cv=71, kgfm=9.7, giro_cv=5750, giro_torque=4250, corte=6300, tipo="aspirado", peso=910),
        padrao=dict(cor="#9aa0a6", acabamento="metal", placa="GEQUATR", roda="gota", aro=17),
        sub="hatch anos 2000 · suspensão a ar", comp=3.93,
        ajuste=dict(dy=0.13, dz=0.095, axF=1.235, axR=-1.235, W=1.62, wy=0.29, ra=0.29),
        emblemas=[("frisos", (-0.13, 0.45, 1.85), (0.13, 0.8, 2.2)), ("frisos", (-0.55, 0.82, -1.85), (0.55, 0.96, -1.74))], mat={
            "primary": ("PAINT__lataria", None, 0, 0.4), "interior.1": ("INTERIOR__plastico", PLAST, 0, 0.55),
            "interior.0": ("INTERIOR__grade", PRETO, 0, 0.3), "interior.3": ("CROMO__espelhos", (0.8, 0.8, 0.82), 1, 0.08),
            "interior.7": ("INTERIOR__painel_porta", ESC, 0, 0.8), "interior.11": ("INTERIOR__estofado", CINZA, 0, 0.9),
            "interior.4": ("INTERIOR__carpete", (0.05, 0.05, 0.052), 0, 0.95), "interior.9": ("INTERIOR__metal", METAL, 0.8, 0.4),
            "painel.4": ("INTERIOR__painel4", ESC, 0, 0.6), "painel.1": ("INTERIOR__painel1", ESC, 0, 0.6),
            "painel.6": ("INTERIOR__painel6", PLAST, 0, 0.6), "painel.3": ("INTERIOR__painel3", PLAST, 0, 0.5),
            "painel.5": ("INTERIOR__painel5", CINZA, 0, 0.5), "painel.7": ("INTERIOR__painel7", METAL, 0, 0.5),
            "painel.2": ("INTERIOR__painel2", CINZA, 0, 0.5), "boot_ok.5": ("CROMO__frisos", (0.8, 0.8, 0.82), 1, 0.12),
            "glass": ("GLASS__vidros", (0.08, 0.09, 0.09, 0.4), 0, 0.03), "glass.001": ("LENTE__frente", (0.9, 0.95, 1, 0.2), 0, 0.03),
            "glass.002": ("TAIL__tras_redonda", (0.6, 0.02, 0.02), 0, 0.1), "glass.003": ("vidro_reservatorio", CLARINHO, 0, 0.3),
            "right_front_light": ("REFLETOR__farol", (0.9, 0.9, 0.92), 1, 0.08), "bump_front_ok.10": ("REFLETOR__parabola", None, 1, 0.1),
            "right_rear_light": ("RE__tras", None, 0, 0.1), "carroceria.11": ("TAIL__tras", (0.5, 0.02, 0.02), 0, 0.12),
            "carroceria.20": ("escapamento", (0.3, 0.29, 0.28), 0.9, 0.45), "carroceria.18": ("motor_bloco", (0.3, 0.3, 0.31), 0.7, 0.5),
            "carroceria.17": ("motor_preto", PLAST, 0, 0.6), "carroceria.12": ("PAINT__fundo", None, 0, 0.5),
            "carroceria.19": ("motor_tampa", (0.02, 0.2, 0.35), 0, 0.5), "carroceria.15": ("motor_dourado", None, 0.3, 0.5)}),
    "voyage": dict(arq="voyage_gl_1.8.glb", nome="Viagem", caixa=True, tex_remendo=[("INTERIOR__estofado", (222, 560, 318, 598), 60)], cartao=[(".", "INTERIOR__plastico", 0.6, 0.0, 0.93, -0.4, 0.5)], forrar=[(("PCA", "PTR"), "PAINT", 0.012, False)], pula=["vidros_portas.py", "forros.py"],
        capo=((-0.75, 0.72, 0.87), (0.73, 0.91, 1.98)), tampa=((-0.7, 0.8, -2.02), (0.67, 0.98, -1.5)),
        preco=20000,
        motor=dict(cv=99, kgfm=14.9, giro_cv=5600, giro_torque=3600, corte=6300, tipo="aspirado", peso=950),
        padrao=dict(cor="#5a1420", acabamento="metal", placa="VIAGEM1", roda="pingo", aro=17),
        sub="sedã quadrado anos 90 · suspensão a ar", comp=4.07, ajuste=dict(W=1.62),
        vidros=[("x", [(-0.69, 0.67, 0.92, 1.05, 0.61, 0.84), (-0.55, 0.53, 1.29, 1.33, 0.28, 0.35)]), ("x", [(-0.69, 0.67, 0.97, 1.32, -1.5, -1.11)]),
                ("z", [(-0.72, -0.54, 0.89, 1.31, -0.37, 0.73)]), ("z", [(0.52, 0.7, 0.89, 1.31, -0.37, 0.73)]),
                ("z", [(-0.72, -0.56, 0.94, 1.28, -1.21, -0.5)]), ("z", [(0.54, 0.7, 0.94, 1.28, -1.21, -0.5)])],
        tira=["Materiais.001", "bory", "marca"], mat={
            "pneu": ("PNEU__velho", None, 0, 0.8), "material": ("ARO__velho", None, 1, 0.3), "bolt": ("ARO__parafuso", None, 1, 0.3),
            "plastic": ("INTERIOR__plastico", (0.45, 0.45, 0.46), 0, 0.6), "body": ("PAINT__lataria", None, 0, 0.4),
            "carpete": ("INTERIOR__forro_teto", None, 0, 0.95), "volante": ("INTERIOR__direcao", None, 0, 0.6),
            "farol": ("LUZ_head__farol", None, 0, 0.15), "lanterna": ("TAIL__tras", None, 0, 0.15),
            "metal": ("CROMO__fechadura", (0.5, 0.5, 0.5), 1, 0.3), "Materiais": ("INTERIOR__estofado", None, 0, 0.9),
            "acetato": ("INTERIOR__relogios", None, 0, 0.4), "radio": ("INTERIOR__som_original", None, 0, 0.5)}),
    "kadett": dict(arq="chevrolet_kadett_brasileiro.glb", nome="Cadete", capo_rx="PAINT", forrar=[(("PCA", "PTR"), "PAINT", 0.012, False), (("PFL", "PFR"), "PAINT", 0.05, True)], cartao=[("Mesh13", "INTERIOR", 0.6, 0.0, 0.95)], fundo=[(-1.8, -0.75, 0.5, 0.72, 0.28, 0.6)], pula=["vidros_portas.py", "forros.py"],
        capo=((-0.7, 0.56, 0.85), (0.7, 0.87, 2.01)), tampa=((-0.76, 0.5, -1.98), (0.76, 1.33, -1.1)),
        preco=22000,
        motor=dict(cv=121, kgfm=17.8, giro_cv=5400, giro_torque=3000, corte=6300, tipo="aspirado", peso=1050),
        padrao=dict(cor="#f4f4f4", acabamento="brilho", placa="CADETE1", roda="concava", aro=17),
        sub="hatch anos 90 · suspensão a ar", comp=4.07,
        tira=["Placa_Azul", "Placa_Branco", "Placa_Parafusos", "Placa_Mercosul", "Placa_Bandeira", "Placa_QRCode",
              ],
        emblemas=[("INTERIOR|CROMO", (-0.23, 0.2, 2.04), (0.22, 0.38, 2.09)), ("INTERIOR|CROMO", (-0.09, 0.565, 1.95), (0.09, 0.64, 2.03)),
                  ("INTERIOR|CROMO", (-0.23, 0.58, -1.94), (0.23, 0.75, -1.9)), ("INTERIOR|CROMO", (-0.63, 0.75, -1.97), (-0.3, 0.82, -1.9)),
                  ("INTERIOR|CROMO", (0.3, 0.75, -1.97), (0.63, 0.82, -1.9)),
                  ("CROMO", (-0.87, 0.34, 0.55), (-0.82, 0.39, 0.72)), ("CROMO", (0.82, 0.34, 0.55), (0.87, 0.39, 0.72))], mat={
            "M_0129_WhiteSmoke": ("ARO__velho", None, 1, 0.3), "material_23": ("ARO__velho2", None, 1, 0.3), "Profiel02": ("PNEU__velho", None, 0, 0.8),
            "Carro_Plastico": ("INTERIOR__preto", PLAST, 0, 0.6), "Carro_Pintura": ("PAINT__lataria", None, 0, 0.4),
            "Carro_Cromado": ("CROMO__detalhes", None, 1, 0.12), "VIDROS": ("GLASS__vidros", (0.03, 0.03, 0.03, 0.6), 0, 0.03),
            "Carro_Vidros": ("LENTE__frente", None, 0, 0.03), "Carro_Vidro_Laranja": ("PISCA__cantos", None, 0, 0.1),
            "Carro_Metal_Farol": ("REFLETOR__farol", None, 1, 0.1), "PISCA": ("PISCA__lampada", None, 0, 0.2),
            "Carro_Espelhos": ("CROMO__espelhos", None, 1, 0.05), "Carro_Vidros_Vermelhos": ("TAIL__tras_lente", (0.6, 0.02, 0.02), 0, 0.1),
            "Carro_Metal_Vermelho": ("TAIL__tras_fundo", (0.5, 0.02, 0.02), 0, 0.3), "FAROL": ("LUZ_head__lampada", None, 0, 0.2),
            "LANTERNA": ("TAIL__tras_lampada", (0.7, 0.02, 0.02), 0, 0.2), "material": ("RE__tras", None, 0, 0.2),
            "Carro_Metal_Laranja": ("PISCA__fundo", None, 0, 0.3), "FREIO": ("TAIL__tras_brake", (0.6, 0.02, 0.02), 0, 0.2)}),
    "opala": dict(arq="opala.glb", nome="Canecão 6", ajuste=dict(teto=1.385), avesso=[("CROMO", (-0.9, 0.38, 1.75), (0.9, 0.62, 2.15))], pula=["vidros_portas.py"], fundo=[(-2.4, -0.95, 0.46, 0.72, 0.36, 0.64)], lentes=[("TAIL__tras", "lanterna")],
        capo=((-0.67, 0.8, 0.8), (0.66, 0.98, 2.03)), tampa=((-0.68, 0.68, -2.53), (0.67, 1.07, -1.82)),
        preco=95000,
        motor=dict(cv=171, kgfm=32.5, giro_cv=4800, giro_torque=2600, corte=5400, tipo="aspirado", peso=1160),
        padrao=dict(cor="#17707f", acabamento="metal", placa="CANECO6", roda="campo", aro=17),
        sub="cupê 6 cilindros anos 70 · suspensão a ar", comp=4.67,
        tira=["Material.008"], emblemas=[("detalhes", (-0.2, 0.28, 1.8), (0.2, 0.5, 2.0))], mat={
            "lataria": ("PAINT__lataria", None, 0, 0.4), "decalcs_capo": ("PAINT__capo", None, 0, 0.4), "portas": ("PAINT__portas", None, 0, 0.4),
            "porta_malas": ("PAINT__tampa", None, 0, 0.4), "teto": ("vinil_teto", (0.03, 0.03, 0.032), 0, 0.75),
            "cromado": ("CROMO__frisos", (0.8, 0.8, 0.82), 1, 0.12), "Material": ("preto_acetinado", PRETO, 0, 0.45),
            "Material.006": ("INTERIOR__estofado", (0.09, 0.09, 0.095), 0, 0.7), "Material.009": ("INTERIOR__estofado2", (0.12, 0.12, 0.125), 0, 0.7),
            "Material.004": ("TAIL__tras", (0.5, 0.02, 0.02), 0, 0.12), "material_0": ("INTERIOR__detalhes", CINZA, 0.2, 0.5),
            "vidros": ("GLASS__vidros", (0.1, 0.11, 0.1, 0.4), 0, 0.03), "Material.001": ("GLASS__parabrisa", (0.1, 0.11, 0.1, 0.4), 0, 0.03),
            "Material.003": ("PISCA__cantos", None, 0, 0.1), "Material.002": ("LUZ_head__farol", None, 0, 0.1), "Pneu": ("PNEU__velho", None, 0, 0.8)}),
}


def amostra(g, mi):
    """textura de cor do material como matriz (0..1)"""
    import io
    from PIL import Image
    t = g.j["materials"][mi]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    im = g.j["images"][g.j["textures"][t]["source"]]
    return np.asarray(Image.open(io.BytesIO(g.view_bytes(im["bufferView"]))).convert("RGB"), np.float32) / 255


def preparar(cid, pasta, sai):
    c = CARROS[cid]
    g = GLB(os.path.join(pasta, c["arq"]))
    ms = g.j["materials"]
    nomes = [m.get("name", "") for m in ms]
    tira = set(c.get("tira", []))
    # triângulos que na textura não são da cor da lataria (borracha, para-choque preto) viram outro material
    for alvo, (novo, lim) in c.get("tex_pinta", {}).items():
        mi = nomes.index(alvo)
        img = amostra(g, mi)
        lum = img.mean(2)
        h, w = lum.shape
        ms.append({"name": novo, "pbrMetallicRoughness": {"baseColorFactor": [*PLAST, 1], "metallicFactor": 0, "roughnessFactor": 0.6}})
        nomes.append(novo)
        for m in g.j["meshes"]:
            novas = []
            for p in m["primitives"]:
                if p.get("material") != mi:
                    continue
                uv = g.accessor(p["attributes"]["TEXCOORD_0"])
                idx = g.accessor(p["indices"]).ravel().astype(np.int64).reshape(-1, 3)
                cen = uv[idx].mean(1) % 1.0
                esc = lum[np.clip((cen[:, 1] * h).astype(int), 0, h - 1), np.clip((cen[:, 0] * w).astype(int), 0, w - 1)] < lim
                if esc.any() and not esc.all():
                    q = dict(p, attributes=dict(p["attributes"]), material=len(ms) - 1)
                    q["indices"] = ind(g, idx[esc])
                    p["indices"] = ind(g, idx[~esc])
                    novas.append(q)
                elif esc.all():
                    p["material"] = len(ms) - 1
            m["primitives"] += novas
    for m in g.j["meshes"]:
        m["primitives"] = [p for p in m["primitives"] if nomes[p.get("material", 0)] not in tira]
    mapa, novas = {}, []
    for i, m in enumerate(g.j["meshes"]):
        if m["primitives"]:
            mapa[i] = len(novas)
            novas.append(m)
    g.j["meshes"] = novas
    for n in g.j["nodes"]:
        if "mesh" in n:
            if n["mesh"] in mapa:
                n["mesh"] = mapa[n["mesh"]]
            else:
                del n["mesh"]
    for i, m in enumerate(ms):
        r = c["mat"].get(nomes[i])
        if not r:
            continue
        nome, cor, me, ro = r[:4]
        m["name"] = nome
        pb = m.setdefault("pbrMetallicRoughness", {})
        if cor:
            pb["baseColorFactor"] = list(cor) + ([1.0] if len(cor) == 3 else [])
            m["alphaMode"] = "BLEND" if len(cor) == 4 else m.get("alphaMode", "OPAQUE")
            if len(cor) == 3 and "baseColorTexture" not in pb:
                m["alphaMode"] = "OPAQUE"
        pb["metallicFactor"] = me
        pb["roughnessFactor"] = ro
        pb.pop("metallicRoughnessTexture", None) if me == 0 else None
        if S in r[4:]:
            for k in ("baseColorTexture", "metallicRoughnessTexture"):
                pb.pop(k, None)
            m.pop("normalTexture", None)
        m.pop("extensions", None)
        m["doubleSided"] = True
        if nome.split("__")[0] in ("PAINT", "INTERIOR") or nome.startswith("preto"):
            m["alphaMode"] = "OPAQUE"
    g.salvar(sai)


def ind(g, tri):
    b = np.ascontiguousarray(tri.reshape(-1), np.uint32)
    vi = g.add_view(b.tobytes(), 34963)
    g.j["accessors"].append({"bufferView": vi, "componentType": 5125, "count": int(b.size), "type": "SCALAR"})
    return len(g.j["accessors"]) - 1


def separar_partes(g, lista):
    """(regex do material, canto menor, canto maior, nº exato de triângulos da ilha ou 0, material novo): a ilha dentro da caixa muda de material"""
    import copy
    ms = g.j["materials"]
    for rx, lo, hi, qt, novo in lista:
        n = 0
        for m in g.j["meshes"]:
            m["_novas"] = []
        malha = {id(p): m for m in g.j["meshes"] for p in m["primitives"]}
        for p in g.primitivas():
            nome = ms[p["mat"]].get("name", "")
            if not re.search(rx, nome) or nome == novo:
                continue
            tri = p["idx"].reshape(-1, 3)
            lab = componentes(p["pw"], tri)
            vai = np.zeros(len(tri), bool)
            for k in np.unique(lab):
                s = lab == k
                q = p["pw"][tri[s].ravel()]
                if (qt == 0 or s.sum() == qt) and (q.min(0) >= lo).all() and (q.max(0) <= hi).all():
                    vai |= s
            if not vai.any():
                continue
            n += int(vai.sum())
            mi = next((i for i, x in enumerate(ms) if x.get("name") == novo and x.get("_de") == p["mat"]), None)
            if mi is None:
                x = copy.deepcopy(ms[p["mat"]])
                x["name"] = novo
                x["_de"] = p["mat"]
                ms.append(x)
                mi = len(ms) - 1
            pr = p["prim"]
            if vai.all():
                pr["material"] = mi
            else:
                malha[id(pr)]["_novas"].append(dict(pr, attributes=dict(pr["attributes"]), material=mi, indices=ind(g, tri[vai])))
                pr["indices"] = ind(g, tri[~vai])
        for m in g.j["meshes"]:
            m["primitives"] += m.pop("_novas")
        print("  parte %s: %d triângulos" % (novo, n))
    for x in ms:
        x.pop("_de", None)
        if x.get("name") == "INTERIOR__interior":
            x["pbrMetallicRoughness"].update(baseColorFactor=[0.055, 0.055, 0.058, 1], roughnessFactor=0.85)


def correntes(g):
    """bordas abertas da lataria (contorno das janelas): lista de (caixa, segmentos)"""
    ms = g.j["materials"]
    V, T, o = [], [], 0
    for p in g.primitivas():
        if ms[p["mat"]]["name"].startswith("PAINT"):
            V.append(p["pw"])
            T.append(p["idx"].reshape(-1, 3) + o)
            o += len(p["pw"])
    V, T = np.concatenate(V), np.concatenate(T)
    _, pr, u = np.unique(np.round(V / 0.0008).astype(np.int64), axis=0, return_index=True, return_inverse=True)
    T, P = u.ravel()[T], V[pr]
    E = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]])
    E = np.sort(E[E[:, 0] != E[:, 1]], 1)
    un, c = np.unique(E, axis=0, return_counts=True)
    B = un[c == 1]
    viz = {}
    for a, b in B:
        viz.setdefault(a, []).append(b)
        viz.setdefault(b, []).append(a)
    visto, saida = set(), []
    for s in viz:
        if s in visto:
            continue
        pilha, m = [s], []
        visto.add(s)
        while pilha:
            x = pilha.pop()
            m.append(x)
            for y in viz[x]:
                if y not in visto:
                    visto.add(y)
                    pilha.append(y)
        q = P[m]
        seg = [(P[a], P[b]) for a in m for b in viz[a] if a < b]
        pontas = [P[a] for a in m if len(viz[a]) == 1]
        saida.append((np.array([q[:, 0].min(), q[:, 0].max(), q[:, 1].min(), q[:, 1].max(), q[:, 2].min(), q[:, 2].max()]), seg, pontas))
    return saida


def vidrar(g, lista):
    """cria o vidro que faltou no modelo: superfície esticada entre a borda de cima e a de baixo da janela"""
    cs = correntes(g)
    ms = g.j["materials"]
    ms.append({"name": "GLASS__vidros", "alphaMode": "BLEND", "doubleSided": True,
               "pbrMetallicRoughness": {"baseColorFactor": [0.1, 0.11, 0.1, 0.4], "metallicFactor": 0, "roughnessFactor": 0.03}})
    mat = len(ms) - 1
    for eixo, caixas in lista:
        ax = 0 if eixo == "x" else 2
        seg, pontas = [], []
        for cx in caixas:
            b = min(cs, key=lambda c: np.abs(c[0] - np.array(cx)).sum())
            assert np.abs(b[0] - np.array(cx)).max() < 0.03, cx
            seg += b[1]
            pontas += b[2]
        while len(pontas) >= 2:      # fecha as pontas soltas pela mais perto do mesmo lado
            a = pontas.pop(0)
            k = min(range(len(pontas)), key=lambda i: np.linalg.norm(pontas[i] - a) + (9 if len(caixas) > 1 and abs(pontas[i][1] - a[1]) < 0.1 else 0))
            seg.append((a, pontas.pop(k)))
        A = np.array([s[0] for s in seg])
        B = np.array([s[1] for s in seg])
        t0, t1 = min(A[:, ax].min(), B[:, ax].min()), max(A[:, ax].max(), B[:, ax].max())
        U, M = 28, 6
        grade = np.zeros((U, M, 3))
        for i, t in enumerate(np.linspace(t0 + 0.002, t1 - 0.002, U)):
            cr = (A[:, ax] - t) * (B[:, ax] - t) <= 0
            d = B[cr, ax] - A[cr, ax]
            k = np.where(np.abs(d) < 1e-9, 0.5, (t - A[cr, ax]) / np.where(np.abs(d) < 1e-9, 1, d))[:, None]
            q = A[cr] + (B[cr] - A[cr]) * k
            baixo, cima = q[q[:, 1].argmin()], q[q[:, 1].argmax()]
            grade[i] = baixo + (cima - baixo) * np.linspace(0, 1, M)[:, None]
        V = grade.reshape(-1, 3)
        q = np.arange(U * M).reshape(U, M)
        a, b, c, d = q[:-1, :-1].ravel(), q[1:, :-1].ravel(), q[1:, 1:].ravel(), q[:-1, 1:].ravel()
        T = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
        N = np.zeros_like(V)
        fn = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
        for j in range(3):
            np.add.at(N, T[:, j], fn)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        if (N * (V - [0, 0.7, 0])).sum() < 0:
            N, T = -N, T[:, ::-1]
        g.j["meshes"].append({"name": "vidro", "primitives": [{"attributes": {"POSITION": add_acc(g, V, "VEC3"), "NORMAL": add_acc(g, N, "VEC3")},
                                                               "indices": ind(g, T), "material": mat}]})
        g.j["nodes"].append({"name": "vidro_%s_%.1f_%.1f" % (eixo, V[:, 0].mean(), V[:, 2].mean()), "mesh": len(g.j["meshes"]) - 1})
        g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)
    print("  vidros criados:", len(lista))


def soltar(g, nome, lo, hi, rx="."):
    """tira das malhas as peças soltas que cabem na caixa e põe num nó novo com esse nome (capô, tampa do porta-malas)"""
    ms = g.j["materials"]
    por = {}
    for p in g.primitivas():
        if not re.search(rx, ms[p["mat"]].get("name", "")):
            continue
        tri = p["idx"].reshape(-1, 3)
        lab = componentes(p["pw"], tri)
        vai = np.zeros(len(tri), bool)
        for k in np.unique(lab):
            s = lab == k
            q = p["pw"][tri[s].ravel()]
            if (s.sum() > 24 or not ms[p["mat"]]["name"].startswith(("TAIL", "PISCA", "RE_", "LUZ", "REFLETOR"))) and (q.min(0) >= lo).all() and (q.max(0) <= hi).all():      # (lâmpada da lanterna é menor que isso)
                vai |= s
        if not vai.any():
            continue
        at = p["prim"]["attributes"]
        inv = np.linalg.inv(p["W"][:3, :3]).T
        n = g.accessor(at["NORMAL"]) @ inv.T
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        q = {"POSITION": add_acc(g, p["pw"], "VEC3"), "NORMAL": add_acc(g, n, "VEC3")}
        if "TEXCOORD_0" in at:
            q["TEXCOORD_0"] = at["TEXCOORD_0"]
        por.setdefault(p["mat"], []).append({"attributes": q, "indices": ind(g, tri[vai]), "material": p["mat"]})
        p["prim"]["indices"] = ind(g, tri[~vai]) if not vai.all() else ind(g, tri[:1] * 0)
    prims = [x for v in por.values() for x in v]
    g.j["meshes"].append({"name": nome, "primitives": prims})
    g.j["nodes"].append({"name": nome, "mesh": len(g.j["meshes"]) - 1})
    g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)
    print("  %s: %d pedaços" % (nome, len(prims)), [ms[k]["name"] for k in por])


def material(g, nome, cor, me=0.0, ro=0.6):
    ms = g.j["materials"]
    for i, m in enumerate(ms):
        if m.get("name") == nome:
            return i
    ms.append({"name": nome, "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [*cor, 1.0], "metallicFactor": me, "roughnessFactor": ro}})
    return len(ms) - 1


def nova_malha(g, nome, V, T, mat, N=None, UV=None):
    V = np.asarray(V, np.float32)
    T = np.asarray(T, np.int64)
    if N is None:       # cada face com a sua normal (quina viva)
        V = V[T.ravel()]
        T = np.arange(len(V)).reshape(-1, 3)
        N = np.repeat(np.cross(V[1::3] - V[::3], V[2::3] - V[::3]), 3, 0)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    at = {"POSITION": add_acc(g, V, "VEC3"), "NORMAL": add_acc(g, N, "VEC3")}
    if UV is not None:
        at["TEXCOORD_0"] = add_acc(g, UV, "VEC2")
    g.j["meshes"].append({"name": nome, "primitives": [{"attributes": at, "indices": ind(g, T), "material": mat}]})
    g.j["nodes"].append({"name": nome, "mesh": len(g.j["meshes"]) - 1})
    g.j["scenes"][0]["nodes"].append(len(g.j["nodes"]) - 1)


def fundo(g, c):
    """caixa de dentro (assoalho, laterais por cima da roda e encosto) pra não ver o chão quando abre a tampa ou a porta"""
    z0, z1, hw, w2, y0, y1 = c[:6]        # traseira, encosto do banco, meia largura entre as rodas, meia largura total, assoalho, altura da caixa de roda
    q = []

    def quad(a, b, c_, d):
        i = len(q)
        q.extend([a, b, c_, d])
        return [[i, i + 1, i + 2], [i, i + 2, i + 3]]
    T = quad((-hw, y0, z0), (-hw, y0, z1), (hw, y0, z1), (hw, y0, z0))
    for sx in (-1, 1):
        T += quad((sx * hw, y0, z0), (sx * hw, y1, z0), (sx * hw, y1, z1), (sx * hw, y0, z1))
        T += quad((sx * hw, y1, z0), (sx * w2, y1, z0), (sx * w2, y1, z1), (sx * hw, y1, z1))
    T += quad((-w2, y0, z0), (w2, y0, z0), (w2, y1, z0), (-w2, y1, z0))
    if len(c) == 7 and c[6]:      # parede da frente, embaixo do painel
        T += quad((-w2, y0, z1), (-w2, c[6], z1 + 0.05), (w2, c[6], z1 + 0.05), (w2, y0, z1))
    if len(c) == 6:
        T += quad((-w2, y0, z1), (-w2, y1 + 0.22, z1), (w2, y1 + 0.22, z1), (w2, y0, z1))
    nova_malha(g, "forro_mala_%.1f" % z0, np.array(q), np.array(T), material(g, "INTERIOR__assoalho_mala", (0.045, 0.045, 0.048), 0, 0.95))


def apagar(g, itens):
    """tira triângulos soltos: (regex do material, caixa) — vale o triângulo que tiver os 3 cantos dentro da caixa"""
    ms = g.j["materials"]
    for rx, lo, hi in itens:
        n = 0
        for p in g.primitivas():
            if not re.search(rx, ms[p["mat"]]["name"]):
                continue
            tri = p["idx"].reshape(-1, 3)
            q = p["pw"][tri]
            fora = ((q >= lo) & (q <= hi)).all((1, 2))
            if fora.any():
                n += int(fora.sum())
                p["prim"]["indices"] = ind(g, tri[~fora]) if not fora.all() else ind(g, tri[:1] * 0)
        print("  apagado %s: %d triângulos" % (rx, n))


def remendar_tex(g, itens):
    """tapa um letreiro na textura copiando a faixa de baixo: (material, (x0, y0, x1, y1), quanto descer)"""
    import io
    from PIL import Image
    for nome, (x0, y0, x1, y1), dy in itens:
        m = next(m for m in g.j["materials"] if m["name"] == nome)
        im = g.j["images"][g.j["textures"][m["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
        I = Image.open(io.BytesIO(g.view_bytes(im["bufferView"]))).convert("RGB")
        I.paste(I.crop((x0, y0 + dy, x1, y1 + dy)), (x0, y0))
        b = io.BytesIO()
        I.save(b, "PNG")
        im["bufferView"], im["mimeType"] = g.add_view(b.getvalue()), "image/png"


def enxertar(g, fonte, rx, lo, hi, esc, desl, por_tri=False, menos=()):
    """copia peças de dentro de outro carro da mesma leva (mesma licença CC BY): banco, painel, volante"""
    import copy
    f = GLB("/tmp/pos_%s.glb" % fonte)
    fm = f.j["materials"]
    n = 0
    mapa = {}
    for p in f.primitivas():
        nome = fm[p["mat"]]["name"]
        if not re.search(rx, nome):
            continue
        tri = p["idx"].reshape(-1, 3)
        lab = componentes(p["pw"], tri)
        vai = np.zeros(len(tri), bool)
        for k in np.unique(lab):
            s = lab == k
            q = p["pw"][tri[s].ravel()]
            if not por_tri and (q.min(0) >= lo).all() and (q.max(0) <= hi).all():
                vai |= s
        if por_tri:       # peça soldada no resto do carro: pega só os triângulos de dentro da caixa
            q = p["pw"][tri]
            vai = ((q >= lo) & (q <= hi)).all((1, 2))
            for a, b in menos:       # o que tocar nestas caixas fica de fora (coluna, limpador)
                vai &= ~((np.abs(q) >= a) & (np.abs(q) <= b)).all(2).any(1) if a[0] >= 0 else ~((q >= a) & (q <= b)).all(2).any(1)
        if not vai.any():
            continue
        if p["mat"] not in mapa:
            m = copy.deepcopy(fm[p["mat"]])
            t = m.get("pbrMetallicRoughness", {}).get("baseColorTexture")
            for k in ("normalTexture", "emissiveTexture", "occlusionTexture"):
                m.pop(k, None)
            m["pbrMetallicRoughness"].pop("metallicRoughnessTexture", None)
            if t is not None:
                im = f.j["images"][f.j["textures"][t["index"]]["source"]]
                g.j.setdefault("images", []).append({"mimeType": im["mimeType"], "bufferView": g.add_view(f.view_bytes(im["bufferView"]))})
                g.j.setdefault("textures", []).append({"source": len(g.j["images"]) - 1})
                t["index"] = len(g.j["textures"]) - 1
            g.j["materials"].append(m)
            mapa[p["mat"]] = len(g.j["materials"]) - 1
        at = p["prim"]["attributes"]
        N = f.accessor(at["NORMAL"]) @ np.linalg.inv(p["W"][:3, :3])
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        nova_malha(g, "enxerto_" + nome, p["pw"] * esc + desl, tri[vai], mapa[p["mat"]], N, f.accessor(at["TEXCOORD_0"]) if "TEXCOORD_0" in at else None)
        n += int(vai.sum())
    print("  interior de %s: %d triângulos" % (fonte, n))


def forrar(g, prefixos, rx, dist, mat=None):
    """lado de dentro de capô, tampa e porta que só têm a chapa de fora: a mesma chapa virada pra dentro, um pouco afastada"""
    ms = g.j["materials"]
    for p in g.primitivas():
        partes = p["nome"].split("/")
        pre = next((x for x in partes if x.split("__")[0] in prefixos), None)
        if pre is None or not re.search(rx, ms[p["mat"]]["name"]) or "forro_dentro" in p["nome"]:
            continue
        at = p["prim"]["attributes"]
        N = g.accessor(at["NORMAL"]) @ np.linalg.inv(p["W"][:3, :3])
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        tri = p["idx"].reshape(-1, 3)
        V = p["pw"]
        if pre.startswith(("PF", "PR")):      # porta: só a chapa virada pra fora, abaixo do vidro
            ok = (np.sign(V[tri].mean(1)[:, 0]) * N[tri].mean(1)[:, 0] > 0.35)
            D = np.zeros_like(V)
            D[:, 0] = -np.sign(V[:, 0]) * dist
        else:
            ok = N[tri].mean(1)[:, 1] > -0.2
            D = -N * dist
        if ok.sum() == 0:
            continue
        nova_malha(g, pre.split("__")[0] + "__forro_dentro_%d" % len(g.j["nodes"]), V + D, tri[ok][:, ::-1], mat if mat is not None else p["mat"], -N)


def fatiar(V, N, T, eixo, val):
    """corta os triângulos no plano eixo=val (nenhum triângulo fica atravessado)"""
    d = V[:, eixo] - val
    sd = d[T]
    cruza = (sd.min(1) < -1e-4) & (sd.max(1) > 1e-4)
    fica, novosV, novosN, novosT = [T[~cruza]], [V], [N], []
    n0 = len(V)
    for t in T[cruza]:
        pol = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            i, j = t[a], t[b]
            pol.append((V[i], N[i], d[i]))
            if d[i] * d[j] < 0 and min(abs(d[i]), abs(d[j])) > 1e-5:
                k = d[i] / (d[i] - d[j])
                pol.append((V[i] + (V[j] - V[i]) * k, N[i] + (N[j] - N[i]) * k, 0.0))
        for sinal in (1, -1):
            q = [x for x in pol if x[2] * sinal >= -1e-5]
            if len(q) < 3:
                continue
            novosV.append(np.array([x[0] for x in q])); novosN.append(np.array([x[1] for x in q]))
            novosT += [[n0, n0 + i, n0 + i + 1] for i in range(1, len(q) - 1)]
            n0 += len(q)
    if novosT:
        fica.append(np.array(novosT, np.int64))
    return np.concatenate(novosV), np.concatenate(novosN), np.concatenate(fica)


def ripas(g, x, y0, y1, z, n, mat="preto_ripa"):
    """grade de ripas deitadas em cima de um painel liso: x = meia largura, z = face do painel"""
    m = material(g, mat, (0.035, 0.035, 0.037), 0, 0.45)
    V, T = [], []
    passo = (y1 - y0) / n
    for i in range(n):
        a, b = y0 + passo * (i + 0.18), y0 + passo * (i + 0.72)
        k = len(V)
        for px in (-x, x):
            V += [(px, a, z - 0.004), (px, a + 0.004, z + 0.012), (px, b, z + 0.006), (px, b, z - 0.004)]
        for f in ((0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            T += [[k + f[0], k + f[1], k + f[2]], [k + f[0], k + f[2], k + f[3]]]
        T += [[k, k + 1, k + 2], [k, k + 2, k + 3], [k + 4, k + 6, k + 5], [k + 4, k + 7, k + 6]]
    nova_malha(g, "grade_ripas", V, T, m)


def fendas(g, eixo, sinal, c0, c1, n, comp, larg, inclina=0.0):
    """entradas de ar riscadas na chapa: n rasgos pretos de c0 até c1 (coordenadas dos outros dois eixos), colados na lataria.
    eixo/sinal = de onde se olha (1,+1 = de cima; 0,±1 = de lado)"""
    ms = g.j["materials"]
    A = np.concatenate([p["pw"][p["idx"].reshape(-1, 3)] for p in g.primitivas() if ms[p["mat"]]["name"].startswith("PAINT")])
    o = [i for i in range(3) if i != eixo]
    P2 = A[:, :, o]
    d = (P2[:, 1] - P2[:, 0])[:, [0, 1]]
    e = (P2[:, 2] - P2[:, 0])[:, [0, 1]]
    det = d[:, 0] * e[:, 1] - d[:, 1] * e[:, 0]
    bom = np.abs(det) > 1e-10

    def altura(q):
        w = q - P2[bom, 0]
        u = (w[:, 0] * e[bom, 1] - w[:, 1] * e[bom, 0]) / det[bom]
        v = (d[bom, 0] * w[:, 1] - d[bom, 1] * w[:, 0]) / det[bom]
        ok = (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1.0001)
        T = A[bom][ok]
        h = T[:, 0, eixo] + u[ok] * (T[:, 1, eixo] - T[:, 0, eixo]) + v[ok] * (T[:, 2, eixo] - T[:, 0, eixo])
        return None if not len(h) else float((h * sinal).max() * sinal)
    c0, c1 = np.array(c0, float), np.array(c1, float)
    ao = (c1 - c0) / np.linalg.norm(c1 - c0)       # caminho dos rasgos
    lg = np.array([-ao[1], ao[0]]) + ao * inclina       # comprimento de cada um
    lg /= np.linalg.norm(lg)
    V, T = [], []
    for i in range(n):
        c = c0 + (c1 - c0) * (i / max(n - 1, 1))
        k = len(V)
        for a in np.linspace(-0.5, 0.5, 5):
            for b in (-0.5, 0.5):
                q = c + lg * comp * a + ao * larg * b * (1.0 if abs(a) < 0.45 else 0.55)
                h = altura(q)
                if h is None:
                    break
                x = np.zeros(3)
                x[o], x[eixo] = q, h + sinal * 0.0025
                V.append(x)
        if len(V) - k < 10:
            V = V[:k]
            continue
        for j in range(4):
            a, b, c_, d_ = k + 2 * j, k + 2 * j + 1, k + 2 * j + 3, k + 2 * j + 2
            T += [[a, b, c_], [a, c_, d_]]
    if T:
        nova_malha(g, "fendas", V, T, material(g, "preto_fenda", (0.012, 0.012, 0.012), 0, 0.9))
    print("  fendas:", len(T) // 8)


def avessa(g, itens):
    """peça modelada do avesso (some de fora e aparece por dentro): vira as faces e as normais"""
    ms = g.j["materials"]
    for rx, lo, hi in itens:
        for p in g.primitivas():
            if not re.search(rx, ms[p["mat"]]["name"]):
                continue
            tri = p["idx"].reshape(-1, 3).copy()
            lab = componentes(p["pw"], tri)
            vira = np.zeros(len(tri), bool)
            for k in np.unique(lab):
                q = p["pw"][tri[lab == k].ravel()]
                if (q.min(0) >= lo).all() and (q.max(0) <= hi).all():
                    vira |= lab == k
            if vira.any():
                tri[vira] = tri[vira][:, ::-1]
                p["prim"]["indices"] = ind(g, tri)       # (a normal o compactar acerta sozinho)
                print("  do avesso:", ms[p["mat"]]["name"], int(vira.sum()))


def cartao(g, itens):
    """painel de dentro da porta que veio preso no interior (parede no vão com a porta aberta), e resto do vidro: vai pra porta.
    itens: (regex do nó, regex do material, x mínimo, folga em z, y máximo)"""
    ms = g.j["materials"]
    for pre, lado in (("PFL", -1), ("PFR", 1)):
        D = [p["pw"][p["idx"].ravel()] for p in g.primitivas() if pre + "__door" in p["nome"]]
        if not D:
            return
        D = np.concatenate(D)
        lo, hi = D.min(0), D.max(0)
        for item in itens:
            rn, rm, xm, fz, ym = item[:5]
            zi, zf = item[5:7] if len(item) > 5 else (lo[2] - fz, hi[2] + fz)
            for p in g.primitivas():
                if "/PF" in p["nome"] or not re.search(rn, p["nome"]) or not re.search(rm, ms[p["mat"]]["name"]):
                    continue
                N = g.accessor(p["prim"]["attributes"]["NORMAL"]) @ np.linalg.inv(p["W"][:3, :3])
                N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
                V, T = p["pw"].astype(np.float64), p["idx"].reshape(-1, 3).astype(np.int64)
                perto = (V[T][:, :, 0] * lado).max(1) > xm
                resto, T = T[~perto], T[perto]
                if not len(T):
                    continue
                V2, N2, T2 = fatiar(V, N, T, 2, zi)
                V2, N2, T2 = fatiar(V2, N2, T2, 2, zf)
                V2, N2, T2 = fatiar(V2, N2, T2, 1, lo[1] + 0.02)
                V2, N2, T2 = fatiar(V2, N2, T2, 1, ym)
                V2, N2, T2 = fatiar(V2, N2, T2, 0, xm * lado)
                c = V2[T2].mean(1)
                vai = (c[:, 0] * lado > xm) & (c[:, 2] > zi) & (c[:, 2] < zf) & (c[:, 1] > lo[1] + 0.02) & (c[:, 1] < ym)
                if not vai.any():
                    continue
                nova_malha(g, pre + "__cartao_%d" % len(g.j["nodes"]), V2, T2[vai], p["mat"], N2)
                fim = np.concatenate([resto, T2[~vai]])
                inv = np.linalg.inv(p["W"])
                at = p["prim"]["attributes"]
                L = (np.c_[V2, np.ones(len(V2))] @ inv.T)[:, :3]
                n = N2 @ p["W"][:3, :3]
                novo = {"POSITION": add_acc(g, L.astype(np.float32), "VEC3"), "NORMAL": add_acc(g, (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)).astype(np.float32), "VEC3")}
                p["prim"]["attributes"] = novo
                p["prim"]["indices"] = ind(g, fim if len(fim) else np.zeros((1, 3), np.int64))
                print("  cartão", pre, p["nome"][-20:], ms[p["mat"]]["name"], int(vai.sum()))


def forrar_lado(g, z0, z1, y0, y1, dist, mat):
    """parede de dentro da lateral (do banco de trás, do pé do carona): a chapa de fora copiada pra dentro, pra não ver a rua"""
    ms = g.j["materials"]
    for p in g.primitivas():
        if not ms[p["mat"]]["name"].startswith("PAINT") or re.search(r"/P[A-Z][A-Z]__|forro_", "/" + p["nome"]):
            continue
        N = g.accessor(p["prim"]["attributes"]["NORMAL"]) @ np.linalg.inv(p["W"][:3, :3])
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        tri, V = p["idx"].reshape(-1, 3), p["pw"]
        q = V[tri]
        c = q.mean(1)
        ok = (np.sign(c[:, 0]) * N[tri].mean(1)[:, 0] > 0.35) & (q[..., 2].max(1) > z0) & (q[..., 2].min(1) < z1) & (c[:, 1] > y0) & (c[:, 1] < y1) & (np.abs(c[:, 0]) > 0.5)
        if ok.any():
            D = np.zeros_like(V)
            D[:, 0] = -np.sign(V[:, 0]) * dist
            W_ = V + D
            W_[:, 1] = np.minimum(W_[:, 1], y1)
            W_[:, 2] = np.clip(W_[:, 2], z0, z1)
            nova_malha(g, "forro_lado_%d" % len(g.j["nodes"]), W_, tri[ok][:, ::-1], mat, -N)


def caixa_roda(g, e, fecha):
    """dentro do para-lama: a chapa que veio da cor do carro fica preta; com fecha=True ainda faz a caixa de roda que faltava"""
    ms = g.j["materials"]
    preto = material(g, "preto_interno", (0.02, 0.02, 0.021), 0, 0.95)
    wy, n = float(e["wy"]), 0
    for k, ax in (("f", float(e["axF"])), ("t", float(e["axR"]))):
        R = float(e["arcos"][k][0]) - wy
        lim = float(e["arcos"][k][1]) - 0.075
        for p in g.primitivas():
            if not ms[p["mat"]]["name"].startswith("PAINT") or re.search(r"/P[A-Z][A-Z]__", "/" + p["nome"]):
                continue
            tri = p["idx"].reshape(-1, 3)
            q = p["pw"][tri]
            ok = (np.hypot(q[..., 1] - wy, q[..., 2] - ax) < R + 0.07).all(1) & (np.abs(q[..., 0]).max(1) < lim)
            if ok.any() and not ok.all():
                N = g.accessor(p["prim"]["attributes"]["NORMAL"]) @ np.linalg.inv(p["W"][:3, :3])
                N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
                nova_malha(g, "forro_paralama_%s_%d" % (k, len(g.j["nodes"])), p["pw"], tri[ok], preto, N)
                p["prim"]["indices"] = ind(g, tri[~ok])
                n += int(ok.sum())
        if fecha:
            for p in g.primitivas():       # canto de banco e forro que aparecia dentro da caixa de roda
                if ms[p["mat"]]["name"].startswith("INTERIOR") and not re.search(r"/P[A-Z][A-Z]__", "/" + p["nome"]):
                    tri = p["idx"].reshape(-1, 3)
                    m = p["pw"][tri].mean(1)
                    ok = (np.hypot(m[:, 1] - wy, m[:, 2] - ax) < R + 0.02) & (np.abs(m[:, 0]) > 0.46)
                    if ok.any():
                        p["prim"]["indices"] = ind(g, tri[~ok]) if not ok.all() else ind(g, tri[:1] * 0)
            for sx in (-1, 1):
                a = np.radians(np.linspace(-4, 184, 25))
                yz = np.stack([wy + (R + 0.025) * np.sin(a), ax + (R + 0.025) * np.cos(a)], 1)
                V = [(sx * x, y, z) for x in (0.45, lim + 0.02) for y, z in yz] + [(sx * 0.45, wy, ax)]
                T = [t for i in range(24) for t in ([i, i + 1, 26 + i], [i, 26 + i, 25 + i], [i, i + 1, 50])]
                nova_malha(g, "forro_paralama_%s_%d" % (k, sx), np.array(V), np.array(T), preto)
    print("  caixa de roda: %d triângulos pretos" % n)


def desenho_luz(tipo):
    """textura da lente feita aqui mesmo: farol (refletor com riscos) ou lanterna (prismas)"""
    import io
    from PIL import Image
    n = 256
    y, x = np.mgrid[0:n, 0:n] / (n - 1.0)
    borda = np.clip(np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) / 0.05, 0, 1)
    if tipo == "lanterna":
        px = np.abs((x * 14) % 1 - 0.5) * 2
        py = np.abs((y * 9) % 1 - 0.5) * 2
        v = 0.45 + 0.35 * (1 - px) * (1 - py) + 0.2 * np.exp(-((x - 0.5) ** 2 + (y - 0.5) ** 2) / 0.12)
        v = v * (0.35 + 0.65 * borda)
        im = np.stack([v * 0.62, v * 0.02, v * 0.02], -1)
    else:
        r = np.hypot((x - 0.5), (y - 0.5))
        risco = 0.86 + 0.14 * np.cos(x * np.pi * 2 * 22)
        v = (0.42 + 0.35 * np.exp(-r ** 2 / 0.05) + 0.15 * np.cos(r * 26) * np.exp(-r * 3)) * risco
        v = v * (0.3 + 0.7 * borda)
        im = np.stack([v, v * 0.985, v * 0.95], -1) * 0.62
        if tipo == "farol_pisca":      # pisca laranja na ponta de fora
            pv = 0.5 + 0.35 * (np.abs((y * 16) % 1 - 0.5) * 2) * borda
            fora = x > 0.79
            im[fora] = np.stack([pv, pv * 0.34, pv * 0.02], -1)[fora]
            im[(x > 0.775) & (x < 0.79)] *= 0.25
    b = io.BytesIO()
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(b, "PNG")
    return b.getvalue()


def lentes(g, lista):
    """põe o desenho da lente num farol/lanterna que era cor chapada (cada peça solta recebe o desenho inteiro)"""
    ms = g.j["materials"]
    for nome, tipo in lista:
        g.j.setdefault("images", []).append({"mimeType": "image/png", "bufferView": g.add_view(desenho_luz(tipo))})
        g.j.setdefault("textures", []).append({"source": len(g.j["images"]) - 1})
        ti = len(g.j["textures"]) - 1
        for p in g.primitivas():
            m = ms[p["mat"]]
            if m["name"] != nome:
                continue
            m["alphaMode"] = "OPAQUE"
            m["pbrMetallicRoughness"].update(baseColorTexture={"index": ti}, baseColorFactor=[1, 1, 1, 1], metallicFactor=0, roughnessFactor=0.12)
            tri = p["idx"].reshape(-1, 3)
            lab = componentes(p["pw"], tri)
            at = p["prim"]["attributes"]
            V, N = g.accessor(at["POSITION"]), g.accessor(at["NORMAL"])
            UV = np.zeros((tri.size, 2), np.float32)
            pw = p["pw"][tri.ravel()]
            for k in np.unique(lab):
                s = np.repeat(lab == k, 3)
                q = pw[s]
                a, b = q.min(0), q.max(0)
                UV[s, 0] = (q[:, 0] - a[0]) / max(b[0] - a[0], 1e-4)
                if a[0] + b[0] < 0:       # espelha: u = 1 é sempre a ponta de fora do carro
                    UV[s, 0] = 1 - UV[s, 0]
                UV[s, 1] = 1 - (q[:, 1] - a[1]) / max(b[1] - a[1], 1e-4)
            p["prim"]["attributes"] = {"POSITION": add_acc(g, V[tri.ravel()], "VEC3"), "NORMAL": add_acc(g, N[tri.ravel()], "VEC3"), "TEXCOORD_0": add_acc(g, UV, "VEC2")}
            p["prim"]["indices"] = ind(g, np.arange(tri.size).reshape(-1, 3))


def compactar(g):
    """guarda só os vértices usados (e nada de cor de vértice, tangente ou textura que o material não usa)"""
    ms = g.j["materials"]
    for i, m in enumerate(g.j["meshes"]):      # linha solta (guia do modelador) não é peça
        m["primitives"] = [p for p in m["primitives"] if p.get("mode", 4) == 4]
        if not m["primitives"]:
            for n in g.j["nodes"]:
                if n.get("mesh") == i:
                    del n["mesh"]
    for m in g.j["meshes"]:
        for p in m["primitives"]:
            at = p["attributes"]
            mt = ms[p["material"]] if "material" in p else {}
            tem_tex = any("Texture" in k for k in list(mt) + list(mt.get("pbrMetallicRoughness", {})))
            idx = g.accessor(p["indices"]).ravel().astype(np.int64) if "indices" in p else np.arange(len(g.accessor(at["POSITION"])))
            t3 = idx.reshape(-1, 3)
            idx = t3[(t3[:, 0] != t3[:, 1]) | (len(t3) == 1)].ravel()
            campos = {k: g.accessor(v).astype(np.float32) for k, v in at.items() if k in ("POSITION", "NORMAL") or (k == "TEXCOORD_0" and tem_tex)}
            if "NORMAL" in campos:       # normal virada ao contrário da face (peça espelhada no original): desvira
                V_, N_ = campos["POSITION"], campos["NORMAL"]
                t3 = idx.reshape(-1, 3)
                fn = np.cross(V_[t3[:, 1]] - V_[t3[:, 0]], V_[t3[:, 2]] - V_[t3[:, 0]])
                fn /= max(float(np.abs(fn).max()), 1e-20)
                lab = componentes(V_ / max(float(np.ptp(V_, axis=0).max()), 1e-9) * 4.0, t3)
                voto = np.zeros(int(lab.max()) + 1)
                np.add.at(voto, lab, (fn * N_[t3].mean(1)).sum(1))
                ruim = voto[lab] < 0
                if ruim.any():
                    campos["NORMAL"] = N_.copy()
                    campos["NORMAL"][np.unique(t3[ruim])] *= -1
            junto = np.concatenate([np.round(campos["POSITION"][idx], 6)] + [np.round(campos[k][idx], 3 if k == "NORMAL" else 5) for k in sorted(campos) if k != "POSITION"], 1)
            _, prim, inv = np.unique(junto, axis=0, return_index=True, return_inverse=True)
            fonte = idx[prim]
            novo = {}
            for k, v in campos.items():
                novo[k] = add_acc(g, v[fonte], "VEC2" if k == "TEXCOORD_0" else "VEC3")
            p["attributes"] = novo
            p["indices"] = ind(g, inv.ravel())
    g.limpar()


def limpar_rodas(cid):
    """depois de medir: tira do arquivo a roda original (material PNEU/ARO e peças soltas dentro do cilindro da roda)"""
    import json
    c = next(x for x in json.load(open(os.path.join(RAIZ, "carros.json"), encoding="utf8")) if x["id"] == cid)
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    ms = g.j["materials"]
    ra, W, wy = c["ra"] * 1.04, c["W"], c["wy"]
    tirados = 0
    fora = []
    for p in g.primitivas():
        nome = ms[p["mat"]].get("name", "") if p["mat"] is not None else ""
        cl = nome.split("__")[0]
        tri = p["idx"].reshape(-1, 3)
        if cl in ("PNEU", "ARO"):
            fora.append(p["prim"])
            tirados += len(tri)
            continue
        if cl in ("PAINT", "GLASS", "LENTE", "TAIL", "LUZ_head"):
            continue
        V = p["pw"]
        dentro = np.zeros(len(V), bool)
        for ax in (c["axF"], c["axR"]):
            dentro |= (np.hypot(V[:, 1] - wy, V[:, 2] - ax) < ra) & (np.abs(V[:, 0]) > W / 2 - 0.36)
        if not dentro[tri].any():
            continue
        lab = componentes(V, tri)
        ok = np.ones(len(tri), bool)
        for k in np.unique(lab[dentro[tri].all(1)]):
            s = lab == k
            if dentro[tri[s]].all():
                ok[s] = False
        if ok.all():
            continue
        tirados += int((~ok).sum())
        if ok.any():
            p["prim"]["indices"] = ind(g, tri[ok])
        else:
            fora.append(p["prim"])
    ids = {id(x) for x in fora}
    for m in g.j["meshes"]:
        m["primitives"] = [x for x in m["primitives"] if id(x) not in ids]
    mapa, novas = {}, []
    for i, m in enumerate(g.j["meshes"]):
        if m["primitives"]:
            mapa[i] = len(novas)
            novas.append(m)
    g.j["meshes"] = novas
    for n in g.j["nodes"]:
        if "mesh" in n:
            if n["mesh"] in mapa:
                n["mesh"] = mapa[n["mesh"]]
            else:
                del n["mesh"]
    compactar(g)
    g.salvar(arq)
    print("  rodas velhas: %d triângulos a menos" % tirados)


def ajustar(cid, c):
    """acerto fino depois do importador: posição (dy, dz), medidas, emblemas soltos (ilhas dentro de uma caixa), arcos, motor e preço"""
    import json
    cj = os.path.join(RAIZ, "carros.json")
    carros = json.load(open(cj, encoding="utf8"))
    e = next(x for x in carros if x["id"] == cid)
    aj = c.get("ajuste", {})
    arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
    g = GLB(arq)
    if "dy" in aj:
        n = next(x for x in g.j["nodes"] if x.get("name") == "CarroImportado")
        n["matrix"][13] += aj["dy"]
        n["matrix"][14] += aj["dz"]
    for k in ("axF", "axR", "W", "wy", "ra", "Wt", "teto"):
        if k in aj:
            e[k] = aj[k]
    ms = g.j["materials"]
    for (mats, lo, hi) in c.get("emblemas", []):
        n = 0
        for p in g.primitivas():
            if not re.search(mats, ms[p["mat"]].get("name", "")):
                continue
            tri = p["idx"].reshape(-1, 3)
            lab = componentes(p["pw"], tri)
            ok = np.ones(len(tri), bool)
            for k in np.unique(lab):
                s = lab == k
                q = p["pw"][tri[s].ravel()]
                if (q.min(0) >= lo).all() and (q.max(0) <= hi).all():
                    ok[s] = False
            if ok.all():
                continue
            n += int((~ok).sum())
            if ok.any():
                p["prim"]["indices"] = ind(g, tri[ok])
            else:
                p["prim"]["indices"] = ind(g, tri[:1] * 0)
        print("  emblema %s: %d triângulos" % (mats, n))
    avessa(g, c.get("avesso", []))
    if "partes" in c:
        separar_partes(g, c["partes"])
    if "vidros" in c:
        vidrar(g, c["vidros"])
    if "lentes" in c:
        lentes(g, c["lentes"])
    apagar(g, c.get("apaga", []))
    remendar_tex(g, c.get("tex_remendo", []))
    for x in c.get("enxerto", []):
        enxertar(g, *x)
    for x, y0, z0, y1, z1 in c.get("placa", []):      # chapa preta tapando o vão entre o painel e o para-brisa
        nova_malha(g, "tapa_vao", np.array([(-x, y0, z0), (x, y0, z0), (x, y1, z1), (-x, y1, z1)]), np.array([[0, 2, 1], [0, 3, 2]]), material(g, "INTERIOR__tapa_vao", (0.03, 0.03, 0.032), 0, 0.9))
    for x in c.get("fendas", []):
        fendas(g, *x)
    for x in c.get("ripas", []):
        ripas(g, *x)
    for x in c.get("fundo", []):
        fundo(g, x)
    if c.get("capo"):
        soltar(g, "hood", *c["capo"], rx=c.get("capo_rx", "."))
    if c.get("tampa"):
        soltar(g, "trunk_lid", *c["tampa"])
    compactar(g)
    g.salvar(arq)
    g.salvar("/tmp/pos_%s.glb" % cid)
    # arcos e saia (altura de baixo da lataria entre as rodas)
    g = GLB(arq)
    ms = g.j["materials"]
    P = np.concatenate([p["pw"] for p in g.primitivas()])
    res = {}
    W, wy, ra = float(e["W"]), float(e["wy"]), float(e["ra"])
    for k, ax in (("f", e["axF"]), ("t", e["axR"])):
        q = P[(np.abs(P[:, 2] - ax) < 0.06) & (np.abs(P[:, 0]) > W / 2 - 0.12) & (P[:, 1] > wy + max(0.05, 0.6 * ra))]
        ay = float(q[:, 1].min())
        res[k] = [round(ay, 3), round(float(np.abs(q[q[:, 1] < ay + 0.03][:, 0]).max()), 3)]
    e["arcos"] = res
    B = np.concatenate([p["pw"] for p in g.primitivas() if ms[p["mat"]]["name"].startswith("PAINT")])
    b = B[(np.abs(B[:, 2]) < 0.5) & (np.abs(B[:, 0]) > np.abs(B[:, 0]).max() - 0.2)]
    e["saia"] = round(float(b[:, 1].min()), 3)
    e["motor"] = c["motor"]
    caixa_roda(g, e, c.get("caixa", False))
    g.salvar(arq)
    e["preco"] = c["preco"]
    e["vmax"], e["acc"] = ANDA[cid]
    e["padrao"].update(c.get("padrao", {}))
    json.dump(carros, open(cj, "w", encoding="utf8"), ensure_ascii=False, indent=1)
    print("  arcos", res, "saia", e["saia"])


# velocidade final (m/s, sem preparação) e arrancada de cada um, na mesma régua dos carros antigos
ANDA = {"e36": [58, 11.2], "opala": [55, 10.8], "civic98": [54, 10.0], "kadett": [52, 9.2], "voyage": [50, 8.6], "xr3": [48, 8.1], "golg4": [47, 7.8], "chevette": [45, 7.3], "uno": [44, 7.2], "f147": [43, 7.0]}


def main():
    pasta = sys.argv[1]
    for cid in sys.argv[2:] or CARROS:
        c = CARROS[cid]
        tmp = "/tmp/pre_%s.glb" % cid
        preparar(cid, pasta, tmp)
        cmd = [sys.executable, os.path.join(RAIZ, "ferramentas", "importar_carro.py"), tmp, "--id", cid, "--nome", c["nome"], "--sub", c["sub"],
               "--comprimento", str(c["comp"]), "--base", "sandero"] + (["--virar"] if c.get("virar") else [])
        r = subprocess.run(cmd, capture_output=True, text=True)
        print("\n".join(x for x in r.stdout.splitlines() if re.search(r"==|compr|\*|mater", x)), r.stderr[-600:])
        limpar_rodas(cid)
        ajustar(cid, c)
        f = os.path.join(RAIZ, "ferramentas")
        for passo in ([] if cid == "golg4" else [["separar_portas.py", cid, "--salvar"]]) + [["portas.py", cid], ["forros.py", cid, "--salvar"], ["vidros_portas.py", cid]]:
            if passo[0] in c.get("pula", []):
                continue
            r = subprocess.run([sys.executable, os.path.join(f, passo[0])] + passo[1:], capture_output=True, text=True)
            print("   ", passo[0], r.stdout.strip().replace("\n", " / ")[:300], r.stderr[-500:])
        if "forrar" in c:
            arq = os.path.join(RAIZ, "modelos", "carros", cid + ".glb")
            g = GLB(arq)
            escuro = material(g, "INTERIOR__forro_porta", (0.05, 0.05, 0.053), 0, 0.85)
            for p in g.primitivas():       # risco preto da fresta não anda com a porta
                if g.j["materials"][p["mat"]]["name"] == "preto_frestas" and "/PF" in p["nome"]:
                    p["prim"]["indices"] = ind(g, p["idx"].reshape(-1, 3)[:1] * 0)
            if "cartao" in c:
                cartao(g, c["cartao"])
            compactar(g)                   # as normais viradas são acertadas aqui, antes de copiar a chapa pra dentro
            g.salvar(arq)
            g = GLB(arq)
            escuro = next(i for i, m in enumerate(g.j["materials"]) if m["name"] == "INTERIOR__forro_porta") if any(m["name"] == "INTERIOR__forro_porta" for m in g.j["materials"]) else material(g, "INTERIOR__forro_porta", (0.05, 0.05, 0.053), 0, 0.85)
            for pre, rx, dist, esc in c["forrar"]:
                forrar(g, pre, rx, dist, escuro if esc else None)
            for x in c.get("forro_lado", []):
                forrar_lado(g, *x, escuro)
            compactar(g)
            g.salvar(arq)


if __name__ == "__main__":
    main()
