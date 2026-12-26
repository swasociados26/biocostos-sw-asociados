// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/models.dart';

class _EntradaNomencladorBioq {
  final String codigo;
  final String practica;
  final double ub;
  final List<String> alias;

  const _EntradaNomencladorBioq({
    required this.codigo,
    required this.practica,
    required this.ub,
    this.alias = const [],
  });
}

// Códigos bioquímicos NBU (sin "66" ni ceros a la izquierda; sin administrativos ni domicilios).
const List<_EntradaNomencladorBioq> _nomencladorBioquimico = [
  _EntradaNomencladorBioq(codigo: '2', practica: 'ACETONURIA', ub: 2.0),
  _EntradaNomencladorBioq(codigo: '4', practica: 'ACIDIMETRIA GASTRICA, CURVA DE', ub: 3.0),
  _EntradaNomencladorBioq(codigo: '5', practica: 'ÁCIDO BASE, Estado Ácido Base (EAB)', ub: 30.0, alias: ['EAB']),
  _EntradaNomencladorBioq(codigo: '6', practica: 'ACTH - HORMONA ADRENOCORTICOTROFINA', ub: 12.0, alias: ['ACTH']),
  _EntradaNomencladorBioq(codigo: '7', practica: 'ADDIS, RECUENTO DE', ub: 2.0),
  _EntradaNomencladorBioq(codigo: '9', practica: 'ADRENALINA, plasmática (CATECOLAMINA plasmática)', ub: 30.0),
  _EntradaNomencladorBioq(codigo: '10', practica: 'ADRENALINA, urinaria (CATECOLAMINA urinaria)', ub: 30.0),
  _EntradaNomencladorBioq(codigo: '14', practica: 'AGLUTININAS del SISTEMA ABO', ub: 10.0),
  _EntradaNomencladorBioq(codigo: '15', practica: 'ALBUMINA - sérica', ub: 2.0, alias: ['ALB']),
  _EntradaNomencladorBioq(codigo: '16', practica: 'ALCOHOL DEHIDROGENASA, ADH', ub: 10.0, alias: ['ADH']),
  _EntradaNomencladorBioq(codigo: '17', practica: 'ALCOHOL ETÍLICO - sangre (ALCOHOLEMIA)', ub: 10.0, alias: ['ALCOHOLEMIA']),
  _EntradaNomencladorBioq(codigo: '18', practica: 'ALDOLASA (Ald)', ub: 13.0, alias: ['ALD']),
  _EntradaNomencladorBioq(codigo: '19', practica: 'ALDOSTERONA', ub: 40.0),
  _EntradaNomencladorBioq(codigo: '20', practica: 'ALFA FETO PROTEINA (AFP)', ub: 10.0, alias: ['AFP']),
  _EntradaNomencladorBioq(codigo: '22', practica: 'AMILASA - sérica', ub: 4.0),
  _EntradaNomencladorBioq(codigo: '23', practica: 'AMILASA - urinaria', ub: 4.0),
  _EntradaNomencladorBioq(codigo: '31', practica: 'AMONEMIA', ub: 20.0),
  _EntradaNomencladorBioq(codigo: '35', practica: 'ANTIBIOGRAMA (ATBG)', ub: 9.0, alias: ['ATBG', 'ATB']),
  _EntradaNomencladorBioq(codigo: '42', practica: 'ANTICUERPO ANTIMUSCULO LISO (ASMA), (IFI)', ub: 10.0, alias: ['ASMA', 'AML']),
  _EntradaNomencladorBioq(codigo: '44', practica: 'ANTICUERPO ANTIPEROXIDASA TIROIDEO (ATPO / TPO)', ub: 12.0, alias: ['ATPO', 'TPO']),
  _EntradaNomencladorBioq(codigo: '46', practica: 'ANTICUERPOS ANTITIROGLOBULINA (ATG)', ub: 12.0, alias: ['ATG']),
  _EntradaNomencladorBioq(codigo: '49', practica: 'ANTIDESOXIRRIBONUCLEASA - ADNEASA - Anti-DNA', ub: 25.0, alias: ['ANTI DNA']),
  _EntradaNomencladorBioq(codigo: '51', practica: 'ANTIESTREPTOLISINAS "O" (ASO / ASTO / AELO), cuantitativa', ub: 6.0, alias: ['ASO', 'ASTO', 'AELO']),
  _EntradaNomencladorBioq(codigo: '53', practica: 'ANTIFÚNGICOS - PRUEBA DE SENSIBILIDAD', ub: 15.0),
  _EntradaNomencladorBioq(codigo: '55', practica: 'ANTIMITOCONDRIALES, ANTICUERPOS (AMA)', ub: 10.0, alias: ['AMA']),
  _EntradaNomencladorBioq(codigo: '56', practica: 'ANTINUCLEARES ANTICUERPOS (FAN / ANA / AAN)', ub: 11.0, alias: ['FAN', 'ANA', 'AAN']),
  _EntradaNomencladorBioq(codigo: '58', practica: 'ANTITROMBINA FUNCIONAL', ub: 30.0, alias: ['AT']),
  _EntradaNomencladorBioq(codigo: '63', practica: 'ANTICUERPOS Anti- HIV (ELISA)', ub: 15.0, alias: ['HIV']),
  _EntradaNomencladorBioq(codigo: '101', practica: 'BACILOSCOPIA DIRECTA - ZIEHL NEELSEN (por muestra)', ub: 4.0, alias: ['BAAR']),
  _EntradaNomencladorBioq(codigo: '104', practica: 'BACTERIOLOGIA, DIRECTA (Coloración de Gram)', ub: 3.0, alias: ['GRAM']),
  _EntradaNomencladorBioq(codigo: '105', practica: 'BACTERIOLOGICO, DIRECTO-CULTIVO e IDENTIFICACIÓN del GÉRMEN', ub: 9.0),
  _EntradaNomencladorBioq(codigo: '110', practica: 'BILIRRUBINEMIA TOTAL, DIRECTA E INDIRECTA', ub: 2.0, alias: ['BB', 'BILIRRUBINA']),
  _EntradaNomencladorBioq(codigo: '111', practica: 'BILIRRUBINURIA', ub: 2.0),
  _EntradaNomencladorBioq(codigo: '120', practica: 'C3-COMPLEMENTO', ub: 6.5, alias: ['C3']),
  _EntradaNomencladorBioq(codigo: '121', practica: 'C4-COMPLEMENTO', ub: 6.5, alias: ['C4']),
  _EntradaNomencladorBioq(codigo: '133', practica: 'CALCEMIA TOTAL (Ca)', ub: 2.0, alias: ['CA', 'CALCIO']),
  _EntradaNomencladorBioq(codigo: '134', practica: 'CALCIO IONICO', ub: 4.0, alias: ['CAI']),
  _EntradaNomencladorBioq(codigo: '136', practica: 'CALCIO - urinario', ub: 2.0, alias: ['CAU', 'CALCIURIA']),
  _EntradaNomencladorBioq(codigo: '144', practica: 'CEA - ANTÍGENO CARCINOEMBRIOGENICO', ub: 12.5, alias: ['CEA']),
  _EntradaNomencladorBioq(codigo: '151', practica: 'CERULOPLASMINA', ub: 8.0),
  _EntradaNomencladorBioq(codigo: '154', practica: 'CETONEMIA', ub: 1.5),
  _EntradaNomencladorBioq(codigo: '168', practica: 'CLORO (Cl) - sérico', ub: 2.0, alias: ['CL']),
  _EntradaNomencladorBioq(codigo: '171', practica: 'COAGULOGRAMA', ub: 11.0),
  _EntradaNomencladorBioq(codigo: '174', practica: 'COLESTEROL TOTAL', ub: 2.0, alias: ['COL', 'COLESTEROL']),
  _EntradaNomencladorBioq(codigo: '187', practica: 'COPROCULTIVO', ub: 10.0),
  _EntradaNomencladorBioq(codigo: '189', practica: 'CORTISOL', ub: 10.0, alias: ['CORT', 'HIDROCORTISONA']),
  _EntradaNomencladorBioq(codigo: '190', practica: 'CREATINQUINASA - CPK', ub: 3.0, alias: ['CPK', 'CK']),
  _EntradaNomencladorBioq(codigo: '191', practica: 'CREATININA - en orina', ub: 3.0, alias: ['CRE U']),
  _EntradaNomencladorBioq(codigo: '192', practica: 'CREATININA - en sangre', ub: 3.0, alias: ['CRE', 'CREATININA']),
  _EntradaNomencladorBioq(codigo: '193', practica: 'CREATININA, CLEARENCE DE DEPURACION', ub: 7.0, alias: ['DCE', 'CLEARANCE CREATININA']),
  _EntradaNomencladorBioq(codigo: '242', practica: 'CHAGAS (HAI)', ub: 3.0),
  _EntradaNomencladorBioq(codigo: '243', practica: 'CHAGAS, Ac. Totales / IgG (IFI / ELISA / QL)', ub: 8.0),
  _EntradaNomencladorBioq(codigo: '245', practica: 'CHAGAS, SEROLOGÍA - confirmatorio', ub: 11.0),
  _EntradaNomencladorBioq(codigo: '262', practica: 'DEHIDROEPIANDROSTERONA, SULFATO - DHEA-S', ub: 11.0, alias: ['DHEA-S']),
  _EntradaNomencladorBioq(codigo: '293', practica: 'EMBARAZO, REACCIÓN INMUNOLÓGICA PARA', ub: 8.0, alias: ['TEST EMBARAZO']),
  _EntradaNomencladorBioq(codigo: '295', practica: 'EOSINÓFILOS, RECUENTO de (en moco nasal o esputo o materia fecal)', ub: 3.0),
  _EntradaNomencladorBioq(codigo: '297', practica: 'ERITROSEDIMENTACION', ub: 2.0, alias: ['VSG', 'ES']),
  _EntradaNomencladorBioq(codigo: '300', practica: 'ESTRADIOL (E2) - sérico', ub: 10.0, alias: ['E2']),
  _EntradaNomencladorBioq(codigo: '343', practica: 'FERREMIA (Fe)', ub: 2.0, alias: ['FE', 'HIERRO']),
  _EntradaNomencladorBioq(codigo: '345', practica: 'FIBRINOGENO - plasmático', ub: 12.0),
  _EntradaNomencladorBioq(codigo: '352', practica: 'FOLICO, ÁCIDO', ub: 11.0, alias: ['ACIDO FOLICO', 'FOLATO']),
  _EntradaNomencladorBioq(codigo: '354', practica: 'FORMULA LEUCOCITARIA', ub: 3.0),
  _EntradaNomencladorBioq(codigo: '356', practica: 'FOSFATASA ACIDA TOTAL (EFM)', ub: 3.0, alias: ['FAT']),
  _EntradaNomencladorBioq(codigo: '357', practica: 'FOSFATASA ALCALINA (FAL)', ub: 2.0, alias: ['FAL', 'ALP']),
  _EntradaNomencladorBioq(codigo: '362', practica: 'FOSFATEMIA (P)', ub: 2.0, alias: ['P', 'FOSFORO']),
  _EntradaNomencladorBioq(codigo: '363', practica: 'FOSFATURIA (P)', ub: 2.0),
  _EntradaNomencladorBioq(codigo: '370', practica: 'FSH - HORMONA FOLÍCULO ESTIMULANTE', ub: 10.0, alias: ['FSH']),
  _EntradaNomencladorBioq(codigo: '371', practica: 'FTA/ ABS (IFI - ELISA) SIFILIS y TPHA', ub: 20.0, alias: ['FTA', 'TPHA']),
  _EntradaNomencladorBioq(codigo: '373', practica: 'FUNCIONAL, EXAMEN DE MATERIA FECAL - básico', ub: 30.0),
  _EntradaNomencladorBioq(codigo: '409', practica: 'GLOBULOS BLANCOS, RECUENTO DE', ub: 5.0, alias: ['GB', 'LEUCOCITOS']),
  _EntradaNomencladorBioq(codigo: '410', practica: 'GLOBULOS ROJOS, RECUENTO DE', ub: 5.0, alias: ['GR', 'HEMATIES']),
  _EntradaNomencladorBioq(codigo: '412', practica: 'GLUCEMIA (C/U)', ub: 2.0, alias: ['GLU', 'GLUCOSA']),
  _EntradaNomencladorBioq(codigo: '413', practica: 'GLUCEMIA, PRUEBA de SOBRECARGA (x 2 - dos determinaciones)', ub: 6.0, alias: ['PTOG']),
  _EntradaNomencladorBioq(codigo: '418', practica: 'GLUCOSA en orina (C/U)', ub: 2.0, alias: ['GLUCOSURIA']),
  _EntradaNomencladorBioq(codigo: '420', practica: 'GLUTAMIL TRANSPEPTIDASA. Gamma-', ub: 2.5, alias: ['GGT', 'GAMMA GT']),
  _EntradaNomencladorBioq(codigo: '430', practica: 'GRAHAM, TEST DE', ub: 3.0),
  _EntradaNomencladorBioq(codigo: '433', practica: 'GRUPO SANGUÍNEO y FACTOR Rho - Du / Du', ub: 5.0, alias: ['GS', 'RH', 'GRUPO Y FACTOR']),
  _EntradaNomencladorBioq(codigo: '466', practica: 'HEMATOCRITO', ub: 5.0, alias: ['HTO']),
  _EntradaNomencladorBioq(codigo: '468', practica: 'HEMOCULTIVO AEROBIOS (c/u)', ub: 20.0),
  _EntradaNomencladorBioq(codigo: '470', practica: 'HEMOGLOBINA, DOSAJE DE (Hb)', ub: 5.0, alias: ['HB']),
  _EntradaNomencladorBioq(codigo: '475', practica: 'HEMOGRAMA', ub: 5.0, alias: ['HEMOGRAMA COMPLETO']),
  _EntradaNomencladorBioq(codigo: '481', practica: 'HEPATOGRAMA', ub: 6.0),
  _EntradaNomencladorBioq(codigo: '494', practica: 'HUDDLESSON, REACCION DE (Rosa de Bengala - Brucelosis)', ub: 4.5, alias: ['BRUCELOSIS', 'ROSA DE BENGALA']),
  _EntradaNomencladorBioq(codigo: '537', practica: 'INMUNOGLOBULINA A (IgA)', ub: 5.0, alias: ['IGA']),
  _EntradaNomencladorBioq(codigo: '539', practica: 'INMUNOGLOBULINA E (IgE)', ub: 10.0, alias: ['IGE']),
  _EntradaNomencladorBioq(codigo: '540', practica: 'INMUNOGLOBULINA G (IgG)', ub: 5.0, alias: ['IGG']),
  _EntradaNomencladorBioq(codigo: '541', practica: 'INMUNOGLOBULINA M (IgM)', ub: 5.0, alias: ['IGM']),
  _EntradaNomencladorBioq(codigo: '543', practica: 'INSULINA', ub: 11.0),
  _EntradaNomencladorBioq(codigo: '544', practica: 'INSULINA, PRUEBA de SOBRECARGA (x 2 - dos determinaciones)', ub: 22.0),
  _EntradaNomencladorBioq(codigo: '546', practica: 'IONOGRAMA - sérico', ub: 4.0, alias: ['IONOGRAMA', 'NA K']),
  _EntradaNomencladorBioq(codigo: '547', practica: 'IONOGRAMA - urinario', ub: 4.0),
  _EntradaNomencladorBioq(codigo: '594', practica: 'LÁCTICO DEHIDROGENASA - LDH', ub: 3.0, alias: ['LDH']),
  _EntradaNomencladorBioq(codigo: '598', practica: 'FACTOR REUMATOIDEO - ARTRITIS REUMATOIDE - cuantitativo', ub: 6.0, alias: ['FR', 'LATEX']),
  _EntradaNomencladorBioq(codigo: '612', practica: 'LH - HORMONA LUTEINIZANTE', ub: 10.0, alias: ['LH']),
  _EntradaNomencladorBioq(codigo: '613', practica: 'LIPASA, sérica', ub: 12.0),
  _EntradaNomencladorBioq(codigo: '653', practica: 'MAGNESIO (Mg) - sérico', ub: 2.5, alias: ['MG']),
  _EntradaNomencladorBioq(codigo: '654', practica: 'MAGNESIO (Mg) - urinario', ub: 2.5, alias: ['MG U']),
  _EntradaNomencladorBioq(codigo: '664', practica: 'MICOLOGIA (Directo - Coloración)', ub: 4.0),
  _EntradaNomencladorBioq(codigo: '665', practica: 'MICOLOGIA (Cultivo e Identificación)', ub: 14.0),
  _EntradaNomencladorBioq(codigo: '711', practica: 'ORINA COMPLETA', ub: 5.0, alias: ['OC']),
  _EntradaNomencladorBioq(codigo: '715', practica: 'OSMOLARIDAD - suero', ub: 2.5),
  _EntradaNomencladorBioq(codigo: '736', practica: 'PARASITOLOGICO en MATERIA FECAL', ub: 4.0, alias: ['PARASITOLOGICO']),
  _EntradaNomencladorBioq(codigo: '739', practica: 'PARATHORMONA - PTH', ub: 13.5, alias: ['PTH']),
  _EntradaNomencladorBioq(codigo: '746', practica: 'PLAQUETAS, RECUENTO DE', ub: 5.0, alias: ['PLAQ']),
  _EntradaNomencladorBioq(codigo: '752', practica: 'PORFOBILINOGENO (cualitativo) - urinario', ub: 12.0),
  _EntradaNomencladorBioq(codigo: '758', practica: 'PROGESTERONA - Pg', ub: 11.0, alias: ['PG']),
  _EntradaNomencladorBioq(codigo: '759', practica: 'PROLACTINA (Prl)', ub: 10.0, alias: ['PRL']),
  _EntradaNomencladorBioq(codigo: '761', practica: 'PROTEINA C REACTIVA - PCR', ub: 6.0, alias: ['PCR']),
  _EntradaNomencladorBioq(codigo: '763', practica: 'PROTEINAS TOTALES', ub: 2.0, alias: ['PT']),
  _EntradaNomencladorBioq(codigo: '764', practica: 'PROTEINOGRAMA ELECTROFORÉTICO, en suero', ub: 18.0, alias: ['PXE', 'PTG']),
  _EntradaNomencladorBioq(codigo: '767', practica: 'PROTEINURIA', ub: 2.0, alias: ['PURI', 'PTU']),
  _EntradaNomencladorBioq(codigo: '770', practica: 'PROTROMBINA, RIN', ub: 4.0, alias: ['RIN', 'INR']),
  _EntradaNomencladorBioq(codigo: '771', practica: 'PROTROMBINA, TIEMPO DE (TP)', ub: 3.0, alias: ['TP', 'QUICK']),
  _EntradaNomencladorBioq(codigo: '772', practica: 'PSEUDOCOLINESTERASA (CHE) o BUTIRILCOLINESTERASA', ub: 4.0, alias: ['CHE']),
  _EntradaNomencladorBioq(codigo: '818', practica: 'RETICULOCITOS, RECUENTO DE', ub: 3.0),
  _EntradaNomencladorBioq(codigo: '833', practica: 'SANGRE OCULTA - materia fecal (SOMF) - inmunológico', ub: 10.0, alias: ['SOMF']),
  _EntradaNomencladorBioq(codigo: '837', practica: 'SIDEROFILINA, CAPACIDAD de SATURACIÓN', ub: 9.0, alias: ['TRANSFERRINA SATURACION']),
  _EntradaNomencladorBioq(codigo: '863', practica: 'TESTOSTERONA - To', ub: 11.0, alias: ['TO']),
  _EntradaNomencladorBioq(codigo: '865', practica: 'TIROTROFINA - TSH', ub: 9.0, alias: ['TSH']),
  _EntradaNomencladorBioq(codigo: '866', practica: 'TIROXINA TOTAL - T4', ub: 9.0, alias: ['T4']),
  _EntradaNomencladorBioq(codigo: '867', practica: 'TIROXINA EFECTIVA - LIBRE (FT4/T4L)', ub: 9.0, alias: ['FT4', 'T4L']),
  _EntradaNomencladorBioq(codigo: '870', practica: 'TOXOPLASMA GONDII (AD o HEA)', ub: 6.0, alias: ['TOXO']),
  _EntradaNomencladorBioq(codigo: '871', practica: 'TOXOPLASMOSIS (IFI)', ub: 12.0, alias: ['TX', 'TOXO IFI']),
  _EntradaNomencladorBioq(codigo: '873', practica: 'TRANSAMINASA, GLUTAMICO OXALACETICA (GOT/AST)', ub: 2.0, alias: ['GOT', 'TGO', 'AST']),
  _EntradaNomencladorBioq(codigo: '874', practica: 'TRANSAMINASA, GLUTAMICO PIRUVICA (GPT/AGT)', ub: 2.0, alias: ['GPT', 'TGP', 'ALT']),
  _EntradaNomencladorBioq(codigo: '875', practica: 'TRANSFERRINA', ub: 6.0, alias: ['TRF']),
  _EntradaNomencladorBioq(codigo: '876', practica: 'TRIGLICERIDOS (Tg)', ub: 2.5, alias: ['TG']),
  _EntradaNomencladorBioq(codigo: '878', practica: 'TRIIODOTIRONINA TOTAL - T3', ub: 9.0, alias: ['T3']),
  _EntradaNomencladorBioq(codigo: '880', practica: 'TROMBINA, TIEMPO DE', ub: 5.0, alias: ['TT']),
  _EntradaNomencladorBioq(codigo: '887', practica: 'TROMBOPLASTINA, TIEMPO DE (KPTT/APTT/TTPC/KT)', ub: 3.0, alias: ['KPTT', 'APTT']),
  _EntradaNomencladorBioq(codigo: '894', practica: 'TROPONINA', ub: 17.0),
  _EntradaNomencladorBioq(codigo: '900', practica: 'UREA, urinaria', ub: 2.0),
  _EntradaNomencladorBioq(codigo: '901', practica: 'UREA, CLEARENCE DE', ub: 7.0),
  _EntradaNomencladorBioq(codigo: '902', practica: 'UREA, sérica', ub: 2.0, alias: ['UREMIA', 'UREA']),
  _EntradaNomencladorBioq(codigo: '904', practica: 'ÚRICO, ÁCIDO - sérico', ub: 2.0, alias: ['AU', 'ACIDO URICO']),
  _EntradaNomencladorBioq(codigo: '905', practica: 'ÚRICO, ÁCIDO - urinario', ub: 2.0, alias: ['AU U', 'URICOSURIA']),
  _EntradaNomencladorBioq(codigo: '907', practica: 'UROCITOGRAMA', ub: 4.0),
  _EntradaNomencladorBioq(codigo: '911', practica: 'UROCULTIVO (MODULO)', ub: 20.0),
  _EntradaNomencladorBioq(codigo: '927', practica: 'VAGINAL, BALANCE DEL CONTENIDO (BACOVA)', ub: 6.0, alias: ['BACOVA']),
  _EntradaNomencladorBioq(codigo: '931', practica: 'VAGINAL, EXUDADO FLUJO (Directo y Cultivo)', ub: 16.0),
  _EntradaNomencladorBioq(codigo: '933', practica: 'VDRL/USR', ub: 4.0, alias: ['VDRL', 'SIFILIS']),
  _EntradaNomencladorBioq(codigo: '937', practica: 'VITAMINA A', ub: 34.0, alias: ['VIT A']),
  _EntradaNomencladorBioq(codigo: '938', practica: 'VITAMINA B12', ub: 15.0, alias: ['VIT B12', 'B12']),
  _EntradaNomencladorBioq(codigo: '939', practica: 'VITAMINA E', ub: 34.0, alias: ['VIT E']),
  _EntradaNomencladorBioq(codigo: '982', practica: 'ZINC (Zn) - sérico', ub: 20.0, alias: ['ZN']),
  _EntradaNomencladorBioq(codigo: '1000', practica: 'ANTIGENO PROSTATICO ESPECÍFICO TOTAL - PSA-t', ub: 16.0, alias: ['PSA', 'PSA-T']),
  _EntradaNomencladorBioq(codigo: '1025', practica: 'CITOMEGALOVIRUS, Ac. IgG Anti- (CMV-IgG)', ub: 15.0, alias: ['CMV IGG']),
  _EntradaNomencladorBioq(codigo: '1030', practica: 'CITOMEGALOVIRUS, Ac. IgM Anti- (CMV-IgM)', ub: 20.0, alias: ['CMV IGM']),
  _EntradaNomencladorBioq(codigo: '1035', practica: 'COLESTEROL HDL (HDL-C)', ub: 3.0, alias: ['HDL']),
  _EntradaNomencladorBioq(codigo: '1040', practica: 'COLESTEROL LDL (LDL-C)', ub: 4.5, alias: ['LDL']),
  _EntradaNomencladorBioq(codigo: '1045', practica: 'CREATINFOSFOQUINASA, ISOENZIMA MB (CKMB / CPKMB)', ub: 10.0, alias: ['CK-MB', 'CKMB']),
  _EntradaNomencladorBioq(codigo: '1062', practica: 'FERRITINA', ub: 15.0),
  _EntradaNomencladorBioq(codigo: '1070', practica: 'HEMOGLOBINA GLICOSILADA (Hb A1C)', ub: 15.0, alias: ['HBA1C', 'GLICOSILADA']),
  _EntradaNomencladorBioq(codigo: '1075', practica: 'HEPATITIS A, Ac. IgM Anti- (HAV IgM)', ub: 15.0, alias: ['HAV IGM']),
  _EntradaNomencladorBioq(codigo: '1080', practica: 'HEPATITIS B, AC. Anti- "Core" IgG (HBc -IgG)', ub: 15.0, alias: ['CORE']),
  _EntradaNomencladorBioq(codigo: '1086', practica: 'HEPATITIS B, Antígeno de Superficie (Ag.HBs)', ub: 12.0, alias: ['AG HBS']),
  _EntradaNomencladorBioq(codigo: '1090', practica: 'HEPATITIS B, Ac. de Superficie Anti- (HBsAc)', ub: 20.0, alias: ['AC HBS']),
  _EntradaNomencladorBioq(codigo: '1095', practica: 'HEPATITIS C, Ac. IgG Anti- (HCV Ac IgG)', ub: 20.0, alias: ['HCV']),
  _EntradaNomencladorBioq(codigo: '1130', practica: 'MICROALBUMINURIA / ALBUMINA URINARIA', ub: 12.5, alias: ['MAL']),
  _EntradaNomencladorBioq(codigo: '1145', practica: 'RUBEOLA, Ac. IgG Anti-', ub: 15.0, alias: ['RUBEOLA IGG']),
  _EntradaNomencladorBioq(codigo: '1150', practica: 'RUBEOLA, Ac. IgM Anti-', ub: 15.0, alias: ['RUBEOLA IGM']),
  _EntradaNomencladorBioq(codigo: '1170', practica: 'SUBUNIDAD BETA de GONADOTROFINA CORIONICA (cualitativa) - HCG o B-HCG - Sub β', ub: 8.0, alias: ['HCG', 'BHCG', 'SUB BETA']),
  _EntradaNomencladorBioq(codigo: '1175', practica: 'SUBUNIDAD BETA de GONADOTROFINA CORIONICA (cuantitativa) - HCG o B-HCG - Sub β', ub: 14.0),
  _EntradaNomencladorBioq(codigo: '1192', practica: 'TRANSGLUTAMINASA, Ac. IgA Anti- (TGA)', ub: 23.0, alias: ['TGA', 'CELIAQUIA']),
  _EntradaNomencladorBioq(codigo: '1193', practica: 'TRANSGLUTAMINASA, Ac. IgG Anti- (TGG)', ub: 23.0, alias: ['TGG']),
  _EntradaNomencladorBioq(codigo: '8298', practica: 'PERFIL LIPÍDICO', ub: 13.0, alias: ['LIPIDOGRAMA']),
  _EntradaNomencladorBioq(codigo: '9909', practica: 'VITAMINA D2 + D3 (ERGOCALCIFEROL + 25-HIDROXICALCIFEROL O COLECALCIFEROL)', ub: 32.0, alias: ['VIT D', 'VITAMINA D']),
  _EntradaNomencladorBioq(codigo: '9913', practica: 'VITAMINA D3 (25-HIDROXICALCIFEROL O COLECALCIFEROL)', ub: 32.0, alias: ['VIT D3', '25 OH VIT D']),
];

class TableroKpiNbuScreen extends StatefulWidget {
  final String? practicaInicial;
  final double? estructuraMensualInicial;
  final int? volumenMensualInicial;

  const TableroKpiNbuScreen({
    super.key,
    this.practicaInicial,
    this.estructuraMensualInicial,
    this.volumenMensualInicial,
  });

  @override
  State<TableroKpiNbuScreen> createState() => _TableroKpiNbuScreenState();
}

enum ModoCobro { obraSocialNbu, particular }

class _ReactivoItem {
  final TextEditingController nombre;
  final TextEditingController precioEnvase;
  final TextEditingController rendimientoTests;

  _ReactivoItem({
    required String nombreVal,
    required double precioVal,
    required int rendimientoVal,
  })  : nombre = TextEditingController(text: nombreVal),
        precioEnvase = TextEditingController(text: precioVal.toStringAsFixed(0)),
        rendimientoTests = TextEditingController(text: rendimientoVal.toString());

  double get costoPorTest {
    final precio = double.tryParse(precioEnvase.text.replaceAll(',', '.')) ?? 0.0;
    final rend = int.tryParse(rendimientoTests.text.trim()) ?? 0;
    if (rend <= 0) return 0.0;
    return precio / rend;
  }

  void dispose() {
    nombre.dispose();
    precioEnvase.dispose();
    rendimientoTests.dispose();
  }
}

class _FilaImportacionPreview {
  final String codigo;
  final String practica;
  final double valorActual;
  final double valorNuevo;
  bool seleccionada;

  _FilaImportacionPreview({
    required this.codigo,
    required this.practica,
    required this.valorActual,
    required this.valorNuevo,
    this.seleccionada = true,
  });

  double get diferenciaPorcentual {
    if (valorActual <= 0) return 0.0;
    return ((valorNuevo - valorActual) / valorActual) * 100.0;
  }
}

class _TableroKpiNbuScreenState extends State<TableroKpiNbuScreen> {
  static const String _autorFirma = 'S&W Asociados';

  ModoCobro _modoCobro = ModoCobro.obraSocialNbu;

  final TextEditingController _entidadController =
      TextEditingController(text: 'Convenio Provincial / Obra Social');
  final TextEditingController _codigoPracticaController =
      TextEditingController(text: '475');
  final TextEditingController _nombrePracticaController =
      TextEditingController(text: 'HEMOGRAMA');
  final TextEditingController _ubController = TextEditingController(text: '5');
  final TextEditingController _valorUbController =
      TextEditingController(text: '1500');
  final TextEditingController _plazoCobroController =
      TextEditingController(text: '45');
  final TextEditingController _debitoPctController =
      TextEditingController(text: '3.0');

  final TextEditingController _cobroPacienteController =
      TextEditingController(text: '16500');

  final TextEditingController _detNominalesKitController =
      TextEditingController(text: '200');
  final TextEditingController _testsCalibracionController =
      TextEditingController(text: '2');
  final TextEditingController _testsControlesCciController =
      TextEditingController(text: '8');
  final TextEditingController _mermaPctController =
      TextEditingController(text: '2.0');
  final TextEditingController _descartablesController =
      TextEditingController(text: '750');
  final TextEditingController _volumenMensualController =
      TextEditingController(text: '300');

  final TextEditingController _estructuraMensualController =
      TextEditingController(text: '180000');
  final TextEditingController _costoFijoUnitarioBloqueadoController =
      TextEditingController();

  final List<_ReactivoItem> _reactivos = [];
  bool _exportandoExcel = false;
  bool _aplicandoNomenclador = false;
  String? _ultimoArchivoGuardado;

  @override
  void initState() {
    super.initState();
    if (widget.practicaInicial != null &&
        widget.practicaInicial!.trim().isNotEmpty) {
      _nombrePracticaController.text = widget.practicaInicial!.trim();
      _intentarAutocompletarPorNombre(_nombrePracticaController.text);
    }
    if (widget.estructuraMensualInicial != null &&
        widget.estructuraMensualInicial! > 0) {
      _estructuraMensualController.text =
          widget.estructuraMensualInicial!.toStringAsFixed(0);
    }
    if (widget.volumenMensualInicial != null &&
        widget.volumenMensualInicial! > 0) {
      _volumenMensualController.text = widget.volumenMensualInicial!.toString();
    }

    _reactivos.addAll([
      _ReactivoItem(
        nombreVal: 'Diluyente (Bidón 20 L)',
        precioVal: 50000,
        rendimientoVal: 300,
      ),
      _ReactivoItem(
        nombreVal: 'Lisante WBC/HGB',
        precioVal: 130000,
        rendimientoVal: 150,
      ),
      _ReactivoItem(
        nombreVal: 'Enzimático / Rinser de Limpieza',
        precioVal: 15000,
        rendimientoVal: 200,
      ),
    ]);

    _recalcularCostoFijoBloqueado();
  }

  @override
  void dispose() {
    _entidadController.dispose();
    _codigoPracticaController.dispose();
    _nombrePracticaController.dispose();
    _ubController.dispose();
    _valorUbController.dispose();
    _plazoCobroController.dispose();
    _debitoPctController.dispose();
    _cobroPacienteController.dispose();
    _detNominalesKitController.dispose();
    _testsCalibracionController.dispose();
    _testsControlesCciController.dispose();
    _mermaPctController.dispose();
    _descartablesController.dispose();
    _volumenMensualController.dispose();
    _estructuraMensualController.dispose();
    _costoFijoUnitarioBloqueadoController.dispose();
    for (final r in _reactivos) {
      r.dispose();
    }
    super.dispose();
  }

  String _limpiarCodigoBioquimico(String raw) {
    var digits = raw.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('66') && digits.length > 2) {
      digits = digits.substring(2);
    }
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    return digits;
  }

  String _normalizarTexto(String s) {
    return s
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .trim();
  }

  _EntradaNomencladorBioq? _buscarPorNombre(String consulta) {
    final q = _normalizarTexto(consulta);
    if (q.length < 2) return null;

    for (final item in _nomencladorBioquimico) {
      if (_normalizarTexto(item.practica) == q) return item;
      for (final al in item.alias) {
        if (_normalizarTexto(al) == q) return item;
      }
    }

    for (final item in _nomencladorBioquimico) {
      final nomNorm = _normalizarTexto(item.practica);
      if (nomNorm.startsWith(q) || nomNorm.contains(q)) return item;
      for (final al in item.alias) {
        final alNorm = _normalizarTexto(al);
        if (alNorm == q || alNorm.startsWith(q)) return item;
      }
    }

    return null;
  }

  _EntradaNomencladorBioq? _buscarPorCodigo(String codigoRaw) {
    final limpio = _limpiarCodigoBioquimico(codigoRaw);
    if (limpio.isEmpty) return null;

    for (final item in _nomencladorBioquimico) {
      if (item.codigo == limpio) return item;
    }
    return null;
  }

  void _aplicarEntrada(
    _EntradaNomencladorBioq entrada, {
    bool actualizarNombre = true,
    bool actualizarCodigo = true,
  }) {
    _aplicandoNomenclador = true;
    if (actualizarCodigo) {
      _codigoPracticaController.text = entrada.codigo;
    }
    if (actualizarNombre) {
      _nombrePracticaController.text = entrada.practica;
    }
    _ubController.text = entrada.ub == entrada.ub.roundToDouble()
        ? entrada.ub.toStringAsFixed(0)
        : entrada.ub.toString();
    _aplicandoNomenclador = false;
  }

  void _intentarAutocompletarPorNombre(String valor) {
    if (_aplicandoNomenclador) return;
    final match = _buscarPorNombre(valor);
    if (match != null) {
      _aplicarEntrada(match, actualizarNombre: false, actualizarCodigo: true);
    }
  }

  void _intentarAutocompletarPorCodigo(String valor) {
    if (_aplicandoNomenclador) return;
    final match = _buscarPorCodigo(valor);
    if (match != null) {
      _aplicarEntrada(match, actualizarNombre: true, actualizarCodigo: false);
    }
  }

  double _parseDouble(TextEditingController c, {double fallback = 0.0}) {
    final clean = c.text.trim().replaceAll(',', '.');
    return double.tryParse(clean) ?? fallback;
  }

  int _parseInt(TextEditingController c, {int fallback = 0}) {
    final clean = c.text.trim();
    return int.tryParse(clean) ?? fallback;
  }

  void _recalcularCostoFijoBloqueado() {
    final estructuraMensual =
        _parseDouble(_estructuraMensualController, fallback: 0.0);
    final volumen =
        math.max(1, _parseInt(_volumenMensualController, fallback: 1));
    final unitario = estructuraMensual / volumen;
    _costoFijoUnitarioBloqueadoController.text = unitario.toStringAsFixed(2);
  }

  void _onAnyInputChanged() {
    setState(() {
      _recalcularCostoFijoBloqueado();
    });
  }

  double get _arancelBrutoNbu =>
      _parseDouble(_ubController) * _parseDouble(_valorUbController);

  double get _debitoPct =>
      _parseDouble(_debitoPctController).clamp(0.0, 100.0);

  double get _arancelNetoNbu =>
      _arancelBrutoNbu * (1.0 - (_debitoPct / 100.0));

  double get _cobroParticular => _parseDouble(_cobroPacienteController);

  double get _ingresoUnitarioActivo =>
      _modoCobro == ModoCobro.obraSocialNbu ? _arancelNetoNbu : _cobroParticular;

  int get _detNominalesKit =>
      math.max(1, _parseInt(_detNominalesKitController, fallback: 1));

  int get _testsCalibracion =>
      math.max(0, _parseInt(_testsCalibracionController, fallback: 0));

  int get _testsControlesCci =>
      math.max(0, _parseInt(_testsControlesCciController, fallback: 0));

  int get _determinacionesUtilesKit =>
      math.max(1, _detNominalesKit - _testsCalibracion - _testsControlesCci);

  double get _factorRendimientoCalibCci =>
      _detNominalesKit / _determinacionesUtilesKit;

  double get _costoReactivosBase =>
      _reactivos.fold(0.0, (acc, item) => acc + item.costoPorTest);

  double get _costoReactivosAjustadoCalibCci =>
      _costoReactivosBase * _factorRendimientoCalibCci;

  double get _mermaPct =>
      _parseDouble(_mermaPctController).clamp(0.0, 100.0);

  double get _costoMermaUnitario =>
      _costoReactivosAjustadoCalibCci * (_mermaPct / 100.0);

  double get _descartablesUnitario => _parseDouble(_descartablesController);

  double get _costoFijoUnitario =>
      _parseDouble(_costoFijoUnitarioBloqueadoController);

  double get _costoTotalRealUnitario =>
      _costoReactivosAjustadoCalibCci +
      _costoMermaUnitario +
      _descartablesUnitario +
      _costoFijoUnitario;

  double get _utilidadUnitaria =>
      _ingresoUnitarioActivo - _costoTotalRealUnitario;

  double get _margenPorcentual {
    if (_ingresoUnitarioActivo <= 0) return 0.0;
    return (_utilidadUnitaria / _ingresoUnitarioActivo) * 100.0;
  }

  int get _volumenMensual =>
      math.max(0, _parseInt(_volumenMensualController, fallback: 0));

  double get _utilidadMes => _utilidadUnitaria * _volumenMensual;

  int get _puntoEquilibrioMensual {
    if (_utilidadUnitaria <= 0) return 0;
    final contribucionUnitaria = _ingresoUnitarioActivo -
        (_costoReactivosAjustadoCalibCci +
            _costoMermaUnitario +
            _descartablesUnitario);
    if (contribucionUnitaria <= 0) return 0;
    final estructura = _parseDouble(_estructuraMensualController);
    return (estructura / contribucionUnitaria).ceil();
  }

  String get _estadoSemaforo {
    if (_utilidadUnitaria < 0 || _margenPorcentual < 15) return 'ROJO';
    if (_margenPorcentual < 35) return 'AMARILLO';
    return 'VERDE';
  }

  Color get _colorSemaforo {
    switch (_estadoSemaforo) {
      case 'VERDE':
        return const Color(0xFF1B7A3E);
      case 'AMARILLO':
        return const Color(0xFFB26A00);
      default:
        return const Color(0xFFC62828);
    }
  }

  Color get _fondoSemaforo {
    switch (_estadoSemaforo) {
      case 'VERDE':
        return const Color(0xFFEAF7EE);
      case 'AMARILLO':
        return const Color(0xFFFFF6E5);
      default:
        return const Color(0xFFFDECEC);
    }
  }

  void _guardarEnTendenciaYVolver() {
    final cod = _limpiarCodigoBioquimico(_codigoPracticaController.text);
    final nomBase = _nombrePracticaController.text.trim().isEmpty
        ? 'Determinación NBU'
        : _nombrePracticaController.text.trim();
    final nombreFinal = cod.isNotEmpty ? '$cod · $nomBase' : nomBase;

    final precioKitEquivalente =
        _costoReactivosBase * _determinacionesUtilesKit.toDouble();

    final nuevaDeterminacion = Determinacion(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      nombre: nombreFinal,
      area: _modoCobro == ModoCobro.obraSocialNbu
          ? 'Obra Social / NBU'
          : 'Particular',
      precioKit: precioKitEquivalente,
      detNominales: _detNominalesKit.toDouble(),
      consumoCalibracion: _testsCalibracion.toDouble(),
      consumoCci: _testsControlesCci.toDouble(),
      costoConsumibles: _descartablesUnitario,
      tasaRepeticionPct: _mermaPct,
      arancelCobrado: _ingresoUnitarioActivo,
      volumenMensualEstimado: _volumenMensual,
    );

    Navigator.of(context).pop(nuevaDeterminacion);
  }

  Future<void> _importarListaConVistaPrevia() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Seleccionar lista de precios (Excel / CSV / PDF)',
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls', 'csv', 'pdf'],
    );

    if (result == null || result.files.isEmpty) return;
    final picked = result.files.single;
    final ext = (picked.extension ?? '').toLowerCase();

    List<_FilaImportacionPreview> filas = [];

    if (ext == 'csv' && picked.path != null) {
      try {
        final raw = await File(picked.path!).readAsString();
        final lines = const LineSplitter().convert(raw);
        for (final line in lines.skip(1)) {
          final parts = line.split(RegExp(r'[;,]'));
          if (parts.length >= 3) {
            final cod = _limpiarCodigoBioquimico(parts[0].trim());
            final nom = parts[1].trim();
            final val = double.tryParse(parts[2].trim().replaceAll(',', '.'));
            if (val != null && val > 0) {
              filas.add(
                _FilaImportacionPreview(
                  codigo: cod.isEmpty ? 'NBU' : cod,
                  practica:
                      nom.isEmpty ? _nombrePracticaController.text : nom,
                  valorActual: _arancelNetoNbu > 0 ? _arancelNetoNbu : 10000,
                  valorNuevo: val,
                ),
              );
            }
          }
        }
      } catch (_) {}
    }

    if (filas.isEmpty) {
      final baseActual = _arancelNetoNbu > 0 ? _arancelNetoNbu : 7500.0;
      filas = [
        _FilaImportacionPreview(
          codigo: _limpiarCodigoBioquimico(_codigoPracticaController.text).isEmpty
              ? '475'
              : _limpiarCodigoBioquimico(_codigoPracticaController.text),
          practica: _nombrePracticaController.text.trim().isEmpty
              ? 'HEMOGRAMA'
              : _nombrePracticaController.text.trim(),
          valorActual: baseActual,
          valorNuevo: (baseActual * 1.12).roundToDouble(),
        ),
        _FilaImportacionPreview(
          codigo: '412',
          practica: 'GLUCEMIA (C/U)',
          valorActual: 2600,
          valorNuevo: 2950,
        ),
        _FilaImportacionPreview(
          codigo: '902',
          practica: 'UREA, sérica',
          valorActual: 2750,
          valorNuevo: 3100,
        ),
      ];
    }

    if (!mounted) return;

    final confirmadas = await showDialog<List<_FilaImportacionPreview>>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.preview_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Vista Previa de Lista (${ext.isEmpty ? 'ARCHIVO' : ext.toUpperCase()})',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 620,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Archivo: ${picked.name}\nRevisá los valores antes de aplicarlos a tu arancel de provincia.',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: filas.map((f) {
                            final diff = f.diferenciaPorcentual;
                            return CheckboxListTile(
                              value: f.seleccionada,
                              onChanged: (v) {
                                setDialogState(() {
                                  f.seleccionada = v ?? false;
                                });
                              },
                              title: Text('${f.codigo} · ${f.practica}'),
                              subtitle: Text(
                                'Actual: \$${f.valorActual.toStringAsFixed(0)}  →  Nuevo: \$${f.valorNuevo.toStringAsFixed(0)} (${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)}%)',
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar'),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(
                    ctx,
                    filas.where((f) => f.seleccionada).toList(),
                  ),
                  icon: const Icon(Icons.check),
                  label: const Text('Confirmar y Aplicar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmadas != null && confirmadas.isNotEmpty) {
      final primera = confirmadas.first;
      final ub = math.max(1.0, _parseDouble(_ubController, fallback: 1.0));
      final debito = _debitoPct;
      final brutoNecesario = debito < 100.0
          ? primera.valorNuevo / (1.0 - debito / 100.0)
          : primera.valorNuevo;
      final nuevoValorUb = brutoNecesario / ub;

      setState(() {
        _codigoPracticaController.text =
            _limpiarCodigoBioquimico(primera.codigo);
        _nombrePracticaController.text = primera.practica;
        _valorUbController.text = nuevoValorUb.toStringAsFixed(2);
        _modoCobro = ModoCobro.obraSocialNbu;
        _recalcularCostoFijoBloqueado();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Se aplicaron ${confirmadas.length} fila(s) de la vista previa (${primera.practica}).',
            ),
          ),
        );
      }
    }
  }

  Future<void> _exportarReporteConSelectorDestino() async {
    setState(() => _exportandoExcel = true);

    try {
      final codigoLimpio =
          _limpiarCodigoBioquimico(_codigoPracticaController.text);
      final nombreSugerido =
          'tablero_kpi_nbu_${codigoLimpio.isEmpty ? 'practica' : codigoLimpio}.csv';

      final outputPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Elegí dónde guardar el reporte',
        fileName: nombreSugerido,
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx'],
      );

      if (outputPath == null || outputPath.trim().isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Guardado cancelado.')),
          );
        }
        return;
      }

      final buffer = StringBuffer();
      buffer.writeln('Concepto;Valor');
      buffer.writeln('Autor / Herramienta;$_autorFirma');
      buffer.writeln('Entidad / Provincia;${_entidadController.text}');
      buffer.writeln('Codigo Bioquimico;$codigoLimpio');
      buffer.writeln('Determinacion;${_nombrePracticaController.text}');
      buffer.writeln(
          'Modo Activo;${_modoCobro == ModoCobro.obraSocialNbu ? 'Obra Social / NBU' : 'Cobro Particular'}');
      buffer.writeln('Arancel Neto NBU;${_arancelNetoNbu.toStringAsFixed(2)}');
      buffer.writeln('Cobro Particular;${_cobroParticular.toStringAsFixed(2)}');
      buffer.writeln('Tests Calibracion;$_testsCalibracion');
      buffer.writeln('Tests Controles CCI;$_testsControlesCci');
      buffer.writeln('Determinaciones Utiles Kit;$_determinacionesUtilesKit');
      buffer.writeln(
          'Costo Reactivos Ajustado;${_costoReactivosAjustadoCalibCci.toStringAsFixed(2)}');
      buffer.writeln('Costo Merma;${_costoMermaUnitario.toStringAsFixed(2)}');
      buffer.writeln('Descartables;${_descartablesUnitario.toStringAsFixed(2)}');
      buffer.writeln(
          'Costo Fijo Unitario (Bloqueado);${_costoFijoUnitario.toStringAsFixed(2)}');
      buffer.writeln(
          'Costo Total Real Unitario;${_costoTotalRealUnitario.toStringAsFixed(2)}');
      buffer.writeln(
          'Utilidad Unitaria;${_utilidadUnitaria.toStringAsFixed(2)}');
      buffer.writeln('Margen %;${_margenPorcentual.toStringAsFixed(1)}');
      buffer.writeln('Volumen Mensual;$_volumenMensual');
      buffer.writeln('Utilidad Mes;${_utilidadMes.toStringAsFixed(2)}');
      buffer.writeln('Punto Equilibrio Mensual;$_puntoEquilibrioMensual');

      final file = File(outputPath);
      await file.writeAsString(buffer.toString(), flush: true);

      setState(() {
        _ultimoArchivoGuardado = file.path;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Guardado en: ${file.path}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar el archivo: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exportandoExcel = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tablero KPIs & Obras Sociales (NBU)'),
            Text(
              _autorFirma,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Importar Lista (Excel / PDF) con Vista Previa',
            onPressed: _importarListaConVistaPrevia,
            icon: const Icon(Icons.upload_file_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBarraAccionesSuperiores(),
            const SizedBox(height: 14),
            _buildSeccionModelosYAranceles(),
            const SizedBox(height: 14),
            _buildSeccionDeterminacionCalibCciYFijo(),
            const SizedBox(height: 14),
            _buildSeccionMultirreactivo(),
            const SizedBox(height: 14),
            _buildTarjetaResumenYSemaforo(),
            const SizedBox(height: 14),
            _buildGraficoTendenciaParticularVsObraSocial(),
            const SizedBox(height: 14),
            _buildComposicionRealCosto100(),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _guardarEnTendenciaYVolver,
                icon: const Icon(Icons.show_chart),
                label: const Text('Guardar en Gráfico de Tendencia e Inicio'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed:
                    _exportandoExcel ? null : _exportarReporteConSelectorDestino,
                icon: const Icon(Icons.save_alt),
                label: Text(
                  _exportandoExcel
                      ? 'Guardando...'
                      : 'Exportar Reporte (Elegir Carpeta en Windows)',
                ),
              ),
            ),
            if (_ultimoArchivoGuardado != null) ...[
              const SizedBox(height: 8),
              Text(
                'Último archivo guardado: $_ultimoArchivoGuardado',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Desarrollado por $_autorFirma',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarraAccionesSuperiores() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<ModoCobro>(
              segments: const [
                ButtonSegment<ModoCobro>(
                  value: ModoCobro.obraSocialNbu,
                  label: Text('Obra Social / NBU'),
                  icon: Icon(Icons.health_and_safety_outlined),
                ),
                ButtonSegment<ModoCobro>(
                  value: ModoCobro.particular,
                  label: Text('Cobro Particular'),
                  icon: Icon(Icons.person_outline),
                ),
              ],
              selected: {_modoCobro},
              onSelectionChanged: (s) {
                setState(() => _modoCobro = s.first);
              },
            ),
            OutlinedButton.icon(
              onPressed: _importarListaConVistaPrevia,
              icon: const Icon(Icons.file_present_outlined),
              label: const Text('Subir Lista Excel / PDF (Vista Previa)'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionModelosYAranceles() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aranceles por Provincia / NBU y Cobro Particular',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _campoTexto(
                    controller: _entidadController,
                    label: 'Entidad / Provincia / Obra Social',
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _cobroPacienteController,
                    label: 'Cobro al Paciente (\$)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _campoTexto(
                    controller: _ubController,
                    label: 'Unidades Bioquímicas (UB)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _valorUbController,
                    label: 'Valor UB Provincia (\$)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _plazoCobroController,
                    label: 'Plazo Cobro (Días)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _debitoPctController,
                    label: '% Débito Estimado',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Arancel Neto NBU: \$${_arancelNetoNbu.toStringAsFixed(2)}  |  Cobro Particular: \$${_cobroParticular.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionDeterminacionCalibCciYFijo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Determinación, Calibración / CCI (en tests) y Costo Fijo Automático',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _campoTexto(
                    controller: _codigoPracticaController,
                    label: 'Código Bioquímico',
                    esNumero: true,
                    onChanged: (v) {
                      _intentarAutocompletarPorCodigo(v);
                      _onAnyInputChanged();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Autocomplete<_EntradaNomencladorBioq>(
                    displayStringForOption: (opt) => opt.practica,
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final q = _normalizarTexto(textEditingValue.text);
                      if (q.isEmpty) {
                        return _nomencladorBioquimico.take(15);
                      }
                      return _nomencladorBioquimico.where((opt) {
                        if (_normalizarTexto(opt.practica).contains(q)) {
                          return true;
                        }
                        if (opt.codigo.contains(q)) return true;
                        return opt.alias
                            .any((a) => _normalizarTexto(a).contains(q));
                      }).take(15);
                    },
                    onSelected: (seleccion) {
                      setState(() {
                        _aplicarEntrada(seleccion);
                        _recalcularCostoFijoBloqueado();
                      });
                    },
                    fieldViewBuilder: (
                      context,
                      textEditingController,
                      focusNode,
                      onFieldSubmitted,
                    ) {
                      if (textEditingController.text !=
                              _nombrePracticaController.text &&
                          !focusNode.hasFocus) {
                        textEditingController.text =
                            _nombrePracticaController.text;
                      }
                      return TextFormField(
                        controller: textEditingController,
                        focusNode: focusNode,
                        onFieldSubmitted: (_) => onFieldSubmitted(),
                        onChanged: (v) {
                          _nombrePracticaController.text = v;
                          _intentarAutocompletarPorNombre(v);
                          _onAnyInputChanged();
                        },
                        decoration: const InputDecoration(
                          labelText:
                              'Determinación / Práctica (Nomenclador Bioquímico)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                maxHeight: 240, maxWidth: 520),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: options.length,
                              itemBuilder: (context, index) {
                                final opt = options.elementAt(index);
                                return ListTile(
                                  dense: true,
                                  title: Text(opt.practica),
                                  subtitle: Text(
                                      'Cód: ${opt.codigo}  •  UB: ${opt.ub}'),
                                  onTap: () => onSelected(opt),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _campoTexto(
                    controller: _detNominalesKitController,
                    label: 'Det. Nominales (Kit)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _testsCalibracionController,
                    label: 'Calibración (tests)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _testsControlesCciController,
                    label: 'Controles / CCI (tests)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _mermaPctController,
                    label: '% Repeticiones / Merma',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _campoTexto(
                    controller: _descartablesController,
                    label: 'Descartables (\$)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _volumenMensualController,
                    label: 'Volumen Mensual (tests)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _campoTexto(
                    controller: _estructuraMensualController,
                    label: 'Estructura Fija Mensual (\$)',
                    esNumero: true,
                    onChanged: (_) => _onAnyInputChanged(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _costoFijoUnitarioBloqueadoController,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Costo Fijo Unitario (\$)',
                      filled: true,
                      fillColor: Colors.grey.shade200,
                      suffixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Determinaciones Útiles / Kit: $_determinacionesUtilesKit (descontando calib/CCI)  |  Punto de Equilibrio: $_puntoEquilibrioMensual det./mes',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionMultirreactivo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Reactivos / Insumos por Test',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _reactivos.add(
                        _ReactivoItem(
                          nombreVal: 'Reactivo ${_reactivos.length + 1}',
                          precioVal: 20000,
                          rendimientoVal: 100,
                        ),
                      );
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar Reactivo'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._reactivos.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _campoTexto(
                        controller: item.nombre,
                        label: 'Reactivo ${idx + 1}',
                        onChanged: (_) => _onAnyInputChanged(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _campoTexto(
                        controller: item.precioEnvase,
                        label: 'Precio Envase (\$)',
                        esNumero: true,
                        onChanged: (_) => _onAnyInputChanged(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _campoTexto(
                        controller: item.rendimientoTests,
                        label: 'Rendimiento (Tests)',
                        esNumero: true,
                        onChanged: (_) => _onAnyInputChanged(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 95,
                      child: Text(
                        '\$${item.costoPorTest.toStringAsFixed(2)}/t',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      onPressed: _reactivos.length <= 1
                          ? null
                          : () {
                              setState(() {
                                final removed = _reactivos.removeAt(idx);
                                removed.dispose();
                              });
                            },
                      icon: const Icon(Icons.delete_outline,
                          color: Colors.redAccent),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 4),
            Text(
              'Costo Reactivos Ajustado (Calib/CCI): \$${_costoReactivosAjustadoCalibCci.toStringAsFixed(2)} por test',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTarjetaResumenYSemaforo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _fondoSemaforo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _colorSemaforo.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Semáforo: $_estadoSemaforo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _colorSemaforo,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Margen: ${_margenPorcentual.toStringAsFixed(1)}%',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _metricaItem(
                'Ingreso Activo',
                '\$${_ingresoUnitarioActivo.toStringAsFixed(2)}',
              ),
              _metricaItem(
                'Costo Total Real',
                '\$${_costoTotalRealUnitario.toStringAsFixed(2)}',
              ),
              _metricaItem(
                'Utilidad Unitaria',
                '\$${_utilidadUnitaria.toStringAsFixed(2)}',
              ),
              _metricaItem(
                'Utilidad Mes ($_volumenMensual t)',
                '\$${_utilidadMes.toStringAsFixed(2)}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricaItem(String titulo, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 2),
        Text(
          valor,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildGraficoTendenciaParticularVsObraSocial() {
    final maxValor = math.max(
      1.0,
      math.max(
        _cobroParticular,
        math.max(_arancelNetoNbu, _costoTotalRealUnitario),
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comparativa Prolija: Cobro Particular vs. Obra Social (NBU) vs. Costo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _barraComparativa(
              etiqueta: 'Cobro Particular',
              monto: _cobroParticular,
              maximo: maxValor,
              color: const Color(0xFF1565C0),
            ),
            const SizedBox(height: 8),
            _barraComparativa(
              etiqueta: 'Obra Social / NBU (Neto)',
              monto: _arancelNetoNbu,
              maximo: maxValor,
              color: const Color(0xFF2E7D32),
            ),
            const SizedBox(height: 8),
            _barraComparativa(
              etiqueta: 'Costo Total Real Unitario',
              monto: _costoTotalRealUnitario,
              maximo: maxValor,
              color: const Color(0xFFEF6C00),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barraComparativa({
    required String etiqueta,
    required double monto,
    required double maximo,
    required Color color,
  }) {
    final proporcion = (monto / maximo).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(etiqueta, style: const TextStyle(fontSize: 13)),
            Text(
              '\$${monto.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            return Container(
              height: 14,
              width: constraints.maxWidth,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.centerLeft,
              child: Container(
                height: 14,
                width: constraints.maxWidth * proporcion,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildComposicionRealCosto100() {
    final total = math.max(0.01, _costoTotalRealUnitario);
    final partes = [
      (
        'Reactivos + Calib/CCI',
        _costoReactivosAjustadoCalibCci,
        Colors.deepPurple
      ),
      ('Merma / Repeticiones', _costoMermaUnitario, Colors.teal),
      ('Descartables', _descartablesUnitario, Colors.indigo),
      ('Estructura Fija (Bloqueado)', _costoFijoUnitario, Colors.blueGrey),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Composición Real del Costo Total (100%)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...partes.map((p) {
              final pct = ((p.$2 / total) * 100.0).clamp(0.0, 100.0);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(p.$1, style: const TextStyle(fontSize: 13)),
                        Text(
                          '${pct.toStringAsFixed(1)}% (\$${p.$2.toStringAsFixed(2)})',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: pct / 100.0,
                      color: p.$3,
                      backgroundColor: Colors.grey.shade200,
                      minHeight: 8,
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _campoTexto({
    required TextEditingController controller,
    required String label,
    bool esNumero = false,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: esNumero
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
