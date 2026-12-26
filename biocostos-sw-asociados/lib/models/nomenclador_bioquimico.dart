// BioCostos - Copyright (c) 2026 SW ASOCIADOS. Todos los derechos reservados.
// Software propietario: queda prohibida su copia, modificación, distribución o
// ingeniería inversa sin autorización escrita de SW ASOCIADOS.

// Nomenclador bioquímico NBU (código, práctica, UB y siglas).
// Copia pública de la lista que usa el tablero NBU, para poder consultarla desde otras pantallas.

class EntradaNomencladorBioq {
  final String codigo;
  final String practica;
  final double ub;
  final List<String> alias;

  const EntradaNomencladorBioq({
    required this.codigo,
    required this.practica,
    required this.ub,
    this.alias = const [],
  });
}

class NomencladorBioquimico {
  static const List<EntradaNomencladorBioq> todas = [
    EntradaNomencladorBioq(codigo: '2', practica: 'ACETONURIA', ub: 2.0),
    EntradaNomencladorBioq(codigo: '4', practica: 'ACIDIMETRIA GASTRICA, CURVA DE', ub: 3.0),
    EntradaNomencladorBioq(codigo: '5', practica: 'ÁCIDO BASE, Estado Ácido Base (EAB)', ub: 30.0, alias: ['EAB']),
    EntradaNomencladorBioq(codigo: '6', practica: 'ACTH - HORMONA ADRENOCORTICOTROFINA', ub: 12.0, alias: ['ACTH']),
    EntradaNomencladorBioq(codigo: '7', practica: 'ADDIS, RECUENTO DE', ub: 2.0),
    EntradaNomencladorBioq(codigo: '9', practica: 'ADRENALINA, plasmática (CATECOLAMINA plasmática)', ub: 30.0),
    EntradaNomencladorBioq(codigo: '10', practica: 'ADRENALINA, urinaria (CATECOLAMINA urinaria)', ub: 30.0),
    EntradaNomencladorBioq(codigo: '14', practica: 'AGLUTININAS del SISTEMA ABO', ub: 10.0),
    EntradaNomencladorBioq(codigo: '15', practica: 'ALBUMINA - sérica', ub: 2.0, alias: ['ALB']),
    EntradaNomencladorBioq(codigo: '16', practica: 'ALCOHOL DEHIDROGENASA, ADH', ub: 10.0, alias: ['ADH']),
    EntradaNomencladorBioq(codigo: '17', practica: 'ALCOHOL ETÍLICO - sangre (ALCOHOLEMIA)', ub: 10.0, alias: ['ALCOHOLEMIA']),
    EntradaNomencladorBioq(codigo: '18', practica: 'ALDOLASA (Ald)', ub: 13.0, alias: ['ALD']),
    EntradaNomencladorBioq(codigo: '19', practica: 'ALDOSTERONA', ub: 40.0),
    EntradaNomencladorBioq(codigo: '20', practica: 'ALFA FETO PROTEINA (AFP)', ub: 10.0, alias: ['AFP']),
    EntradaNomencladorBioq(codigo: '22', practica: 'AMILASA - sérica', ub: 4.0),
    EntradaNomencladorBioq(codigo: '23', practica: 'AMILASA - urinaria', ub: 4.0),
    EntradaNomencladorBioq(codigo: '31', practica: 'AMONEMIA', ub: 20.0),
    EntradaNomencladorBioq(codigo: '35', practica: 'ANTIBIOGRAMA (ATBG)', ub: 9.0, alias: ['ATBG', 'ATB']),
    EntradaNomencladorBioq(codigo: '42', practica: 'ANTICUERPO ANTIMUSCULO LISO (ASMA), (IFI)', ub: 10.0, alias: ['ASMA', 'AML']),
    EntradaNomencladorBioq(codigo: '44', practica: 'ANTICUERPO ANTIPEROXIDASA TIROIDEO (ATPO / TPO)', ub: 12.0, alias: ['ATPO', 'TPO']),
    EntradaNomencladorBioq(codigo: '46', practica: 'ANTICUERPOS ANTITIROGLOBULINA (ATG)', ub: 12.0, alias: ['ATG']),
    EntradaNomencladorBioq(codigo: '49', practica: 'ANTIDESOXIRRIBONUCLEASA - ADNEASA - Anti-DNA', ub: 25.0, alias: ['ANTI DNA']),
    EntradaNomencladorBioq(codigo: '51', practica: 'ANTIESTREPTOLISINAS "O" (ASO / ASTO / AELO), cuantitativa', ub: 6.0, alias: ['ASO', 'ASTO', 'AELO']),
    EntradaNomencladorBioq(codigo: '53', practica: 'ANTIFÚNGICOS - PRUEBA DE SENSIBILIDAD', ub: 15.0),
    EntradaNomencladorBioq(codigo: '55', practica: 'ANTIMITOCONDRIALES, ANTICUERPOS (AMA)', ub: 10.0, alias: ['AMA']),
    EntradaNomencladorBioq(codigo: '56', practica: 'ANTINUCLEARES ANTICUERPOS (FAN / ANA / AAN)', ub: 11.0, alias: ['FAN', 'ANA', 'AAN']),
    EntradaNomencladorBioq(codigo: '58', practica: 'ANTITROMBINA FUNCIONAL', ub: 30.0, alias: ['AT']),
    EntradaNomencladorBioq(codigo: '63', practica: 'ANTICUERPOS Anti- HIV (ELISA)', ub: 15.0, alias: ['HIV']),
    EntradaNomencladorBioq(codigo: '101', practica: 'BACILOSCOPIA DIRECTA - ZIEHL NEELSEN (por muestra)', ub: 4.0, alias: ['BAAR']),
    EntradaNomencladorBioq(codigo: '104', practica: 'BACTERIOLOGIA, DIRECTA (Coloración de Gram)', ub: 3.0, alias: ['GRAM']),
    EntradaNomencladorBioq(codigo: '105', practica: 'BACTERIOLOGICO, DIRECTO-CULTIVO e IDENTIFICACIÓN del GÉRMEN', ub: 9.0),
    EntradaNomencladorBioq(codigo: '110', practica: 'BILIRRUBINEMIA TOTAL, DIRECTA E INDIRECTA', ub: 2.0, alias: ['BB', 'BILIRRUBINA']),
    EntradaNomencladorBioq(codigo: '111', practica: 'BILIRRUBINURIA', ub: 2.0),
    EntradaNomencladorBioq(codigo: '120', practica: 'C3-COMPLEMENTO', ub: 6.5, alias: ['C3']),
    EntradaNomencladorBioq(codigo: '121', practica: 'C4-COMPLEMENTO', ub: 6.5, alias: ['C4']),
    EntradaNomencladorBioq(codigo: '133', practica: 'CALCEMIA TOTAL (Ca)', ub: 2.0, alias: ['CA', 'CALCIO']),
    EntradaNomencladorBioq(codigo: '134', practica: 'CALCIO IONICO', ub: 4.0, alias: ['CAI']),
    EntradaNomencladorBioq(codigo: '136', practica: 'CALCIO - urinario', ub: 2.0, alias: ['CAU', 'CALCIURIA']),
    EntradaNomencladorBioq(codigo: '144', practica: 'CEA - ANTÍGENO CARCINOEMBRIOGENICO', ub: 12.5, alias: ['CEA']),
    EntradaNomencladorBioq(codigo: '151', practica: 'CERULOPLASMINA', ub: 8.0),
    EntradaNomencladorBioq(codigo: '154', practica: 'CETONEMIA', ub: 1.5),
    EntradaNomencladorBioq(codigo: '168', practica: 'CLORO (Cl) - sérico', ub: 2.0, alias: ['CL']),
    EntradaNomencladorBioq(codigo: '171', practica: 'COAGULOGRAMA', ub: 11.0),
    EntradaNomencladorBioq(codigo: '174', practica: 'COLESTEROL TOTAL', ub: 2.0, alias: ['COL', 'COLESTEROL']),
    EntradaNomencladorBioq(codigo: '187', practica: 'COPROCULTIVO', ub: 10.0),
    EntradaNomencladorBioq(codigo: '189', practica: 'CORTISOL', ub: 10.0, alias: ['CORT', 'HIDROCORTISONA']),
    EntradaNomencladorBioq(codigo: '190', practica: 'CREATINQUINASA - CPK', ub: 3.0, alias: ['CPK', 'CK']),
    EntradaNomencladorBioq(codigo: '191', practica: 'CREATININA - en orina', ub: 3.0, alias: ['CRE U']),
    EntradaNomencladorBioq(codigo: '192', practica: 'CREATININA - en sangre', ub: 3.0, alias: ['CRE', 'CREATININA']),
    EntradaNomencladorBioq(codigo: '193', practica: 'CREATININA, CLEARENCE DE DEPURACION', ub: 7.0, alias: ['DCE', 'CLEARANCE CREATININA']),
    EntradaNomencladorBioq(codigo: '242', practica: 'CHAGAS (HAI)', ub: 3.0),
    EntradaNomencladorBioq(codigo: '243', practica: 'CHAGAS, Ac. Totales / IgG (IFI / ELISA / QL)', ub: 8.0),
    EntradaNomencladorBioq(codigo: '245', practica: 'CHAGAS, SEROLOGÍA - confirmatorio', ub: 11.0),
    EntradaNomencladorBioq(codigo: '262', practica: 'DEHIDROEPIANDROSTERONA, SULFATO - DHEA-S', ub: 11.0, alias: ['DHEA-S']),
    EntradaNomencladorBioq(codigo: '293', practica: 'EMBARAZO, REACCIÓN INMUNOLÓGICA PARA', ub: 8.0, alias: ['TEST EMBARAZO']),
    EntradaNomencladorBioq(codigo: '295', practica: 'EOSINÓFILOS, RECUENTO de (en moco nasal o esputo o materia fecal)', ub: 3.0),
    EntradaNomencladorBioq(codigo: '297', practica: 'ERITROSEDIMENTACION', ub: 2.0, alias: ['VSG', 'ES']),
    EntradaNomencladorBioq(codigo: '300', practica: 'ESTRADIOL (E2) - sérico', ub: 10.0, alias: ['E2']),
    EntradaNomencladorBioq(codigo: '343', practica: 'FERREMIA (Fe)', ub: 2.0, alias: ['FE', 'HIERRO']),
    EntradaNomencladorBioq(codigo: '345', practica: 'FIBRINOGENO - plasmático', ub: 12.0),
    EntradaNomencladorBioq(codigo: '352', practica: 'FOLICO, ÁCIDO', ub: 11.0, alias: ['ACIDO FOLICO', 'FOLATO']),
    EntradaNomencladorBioq(codigo: '354', practica: 'FORMULA LEUCOCITARIA', ub: 3.0),
    EntradaNomencladorBioq(codigo: '356', practica: 'FOSFATASA ACIDA TOTAL (EFM)', ub: 3.0, alias: ['FAT']),
    EntradaNomencladorBioq(codigo: '357', practica: 'FOSFATASA ALCALINA (FAL)', ub: 2.0, alias: ['FAL', 'ALP']),
    EntradaNomencladorBioq(codigo: '362', practica: 'FOSFATEMIA (P)', ub: 2.0, alias: ['P', 'FOSFORO']),
    EntradaNomencladorBioq(codigo: '363', practica: 'FOSFATURIA (P)', ub: 2.0),
    EntradaNomencladorBioq(codigo: '370', practica: 'FSH - HORMONA FOLÍCULO ESTIMULANTE', ub: 10.0, alias: ['FSH']),
    EntradaNomencladorBioq(codigo: '371', practica: 'FTA/ ABS (IFI - ELISA) SIFILIS y TPHA', ub: 20.0, alias: ['FTA', 'TPHA']),
    EntradaNomencladorBioq(codigo: '373', practica: 'FUNCIONAL, EXAMEN DE MATERIA FECAL - básico', ub: 30.0),
    EntradaNomencladorBioq(codigo: '409', practica: 'GLOBULOS BLANCOS, RECUENTO DE', ub: 5.0, alias: ['GB', 'LEUCOCITOS']),
    EntradaNomencladorBioq(codigo: '410', practica: 'GLOBULOS ROJOS, RECUENTO DE', ub: 5.0, alias: ['GR', 'HEMATIES']),
    EntradaNomencladorBioq(codigo: '412', practica: 'GLUCEMIA (C/U)', ub: 2.0, alias: ['GLU', 'GLUCOSA']),
    EntradaNomencladorBioq(codigo: '413', practica: 'GLUCEMIA, PRUEBA de SOBRECARGA (x 2 - dos determinaciones)', ub: 6.0, alias: ['PTOG']),
    EntradaNomencladorBioq(codigo: '418', practica: 'GLUCOSA en orina (C/U)', ub: 2.0, alias: ['GLUCOSURIA']),
    EntradaNomencladorBioq(codigo: '420', practica: 'GLUTAMIL TRANSPEPTIDASA. Gamma-', ub: 2.5, alias: ['GGT', 'GAMMA GT']),
    EntradaNomencladorBioq(codigo: '430', practica: 'GRAHAM, TEST DE', ub: 3.0),
    EntradaNomencladorBioq(codigo: '433', practica: 'GRUPO SANGUÍNEO y FACTOR Rho - Du / Du', ub: 5.0, alias: ['GS', 'RH', 'GRUPO Y FACTOR']),
    EntradaNomencladorBioq(codigo: '466', practica: 'HEMATOCRITO', ub: 5.0, alias: ['HTO']),
    EntradaNomencladorBioq(codigo: '468', practica: 'HEMOCULTIVO AEROBIOS (c/u)', ub: 20.0),
    EntradaNomencladorBioq(codigo: '470', practica: 'HEMOGLOBINA, DOSAJE DE (Hb)', ub: 5.0, alias: ['HB']),
    EntradaNomencladorBioq(codigo: '475', practica: 'HEMOGRAMA', ub: 5.0, alias: ['HEMOGRAMA COMPLETO']),
    EntradaNomencladorBioq(codigo: '481', practica: 'HEPATOGRAMA', ub: 6.0),
    EntradaNomencladorBioq(codigo: '494', practica: 'HUDDLESSON, REACCION DE (Rosa de Bengala - Brucelosis)', ub: 4.5, alias: ['BRUCELOSIS', 'ROSA DE BENGALA']),
    EntradaNomencladorBioq(codigo: '537', practica: 'INMUNOGLOBULINA A (IgA)', ub: 5.0, alias: ['IGA']),
    EntradaNomencladorBioq(codigo: '539', practica: 'INMUNOGLOBULINA E (IgE)', ub: 10.0, alias: ['IGE']),
    EntradaNomencladorBioq(codigo: '540', practica: 'INMUNOGLOBULINA G (IgG)', ub: 5.0, alias: ['IGG']),
    EntradaNomencladorBioq(codigo: '541', practica: 'INMUNOGLOBULINA M (IgM)', ub: 5.0, alias: ['IGM']),
    EntradaNomencladorBioq(codigo: '543', practica: 'INSULINA', ub: 11.0),
    EntradaNomencladorBioq(codigo: '544', practica: 'INSULINA, PRUEBA de SOBRECARGA (x 2 - dos determinaciones)', ub: 22.0),
    EntradaNomencladorBioq(codigo: '546', practica: 'IONOGRAMA - sérico', ub: 4.0, alias: ['IONOGRAMA', 'NA K']),
    EntradaNomencladorBioq(codigo: '547', practica: 'IONOGRAMA - urinario', ub: 4.0),
    EntradaNomencladorBioq(codigo: '594', practica: 'LÁCTICO DEHIDROGENASA - LDH', ub: 3.0, alias: ['LDH']),
    EntradaNomencladorBioq(codigo: '598', practica: 'FACTOR REUMATOIDEO - ARTRITIS REUMATOIDE - cuantitativo', ub: 6.0, alias: ['FR', 'LATEX']),
    EntradaNomencladorBioq(codigo: '612', practica: 'LH - HORMONA LUTEINIZANTE', ub: 10.0, alias: ['LH']),
    EntradaNomencladorBioq(codigo: '613', practica: 'LIPASA, sérica', ub: 12.0),
    EntradaNomencladorBioq(codigo: '653', practica: 'MAGNESIO (Mg) - sérico', ub: 2.5, alias: ['MG']),
    EntradaNomencladorBioq(codigo: '654', practica: 'MAGNESIO (Mg) - urinario', ub: 2.5, alias: ['MG U']),
    EntradaNomencladorBioq(codigo: '664', practica: 'MICOLOGIA (Directo - Coloración)', ub: 4.0),
    EntradaNomencladorBioq(codigo: '665', practica: 'MICOLOGIA (Cultivo e Identificación)', ub: 14.0),
    EntradaNomencladorBioq(codigo: '711', practica: 'ORINA COMPLETA', ub: 5.0, alias: ['OC']),
    EntradaNomencladorBioq(codigo: '715', practica: 'OSMOLARIDAD - suero', ub: 2.5),
    EntradaNomencladorBioq(codigo: '736', practica: 'PARASITOLOGICO en MATERIA FECAL', ub: 4.0, alias: ['PARASITOLOGICO']),
    EntradaNomencladorBioq(codigo: '739', practica: 'PARATHORMONA - PTH', ub: 13.5, alias: ['PTH']),
    EntradaNomencladorBioq(codigo: '746', practica: 'PLAQUETAS, RECUENTO DE', ub: 5.0, alias: ['PLAQ']),
    EntradaNomencladorBioq(codigo: '752', practica: 'PORFOBILINOGENO (cualitativo) - urinario', ub: 12.0),
    EntradaNomencladorBioq(codigo: '758', practica: 'PROGESTERONA - Pg', ub: 11.0, alias: ['PG']),
    EntradaNomencladorBioq(codigo: '759', practica: 'PROLACTINA (Prl)', ub: 10.0, alias: ['PRL']),
    EntradaNomencladorBioq(codigo: '761', practica: 'PROTEINA C REACTIVA - PCR', ub: 6.0, alias: ['PCR']),
    EntradaNomencladorBioq(codigo: '763', practica: 'PROTEINAS TOTALES', ub: 2.0, alias: ['PT']),
    EntradaNomencladorBioq(codigo: '764', practica: 'PROTEINOGRAMA ELECTROFORÉTICO, en suero', ub: 18.0, alias: ['PXE', 'PTG']),
    EntradaNomencladorBioq(codigo: '767', practica: 'PROTEINURIA', ub: 2.0, alias: ['PURI', 'PTU']),
    EntradaNomencladorBioq(codigo: '770', practica: 'PROTROMBINA, RIN', ub: 4.0, alias: ['RIN', 'INR']),
    EntradaNomencladorBioq(codigo: '771', practica: 'PROTROMBINA, TIEMPO DE (TP)', ub: 3.0, alias: ['TP', 'QUICK']),
    EntradaNomencladorBioq(codigo: '772', practica: 'PSEUDOCOLINESTERASA (CHE) o BUTIRILCOLINESTERASA', ub: 4.0, alias: ['CHE']),
    EntradaNomencladorBioq(codigo: '818', practica: 'RETICULOCITOS, RECUENTO DE', ub: 3.0),
    EntradaNomencladorBioq(codigo: '833', practica: 'SANGRE OCULTA - materia fecal (SOMF) - inmunológico', ub: 10.0, alias: ['SOMF']),
    EntradaNomencladorBioq(codigo: '837', practica: 'SIDEROFILINA, CAPACIDAD de SATURACIÓN', ub: 9.0, alias: ['TRANSFERRINA SATURACION']),
    EntradaNomencladorBioq(codigo: '863', practica: 'TESTOSTERONA - To', ub: 11.0, alias: ['TO']),
    EntradaNomencladorBioq(codigo: '865', practica: 'TIROTROFINA - TSH', ub: 9.0, alias: ['TSH']),
    EntradaNomencladorBioq(codigo: '866', practica: 'TIROXINA TOTAL - T4', ub: 9.0, alias: ['T4']),
    EntradaNomencladorBioq(codigo: '867', practica: 'TIROXINA EFECTIVA - LIBRE (FT4/T4L)', ub: 9.0, alias: ['FT4', 'T4L']),
    EntradaNomencladorBioq(codigo: '870', practica: 'TOXOPLASMA GONDII (AD o HEA)', ub: 6.0, alias: ['TOXO']),
    EntradaNomencladorBioq(codigo: '871', practica: 'TOXOPLASMOSIS (IFI)', ub: 12.0, alias: ['TX', 'TOXO IFI']),
    EntradaNomencladorBioq(codigo: '873', practica: 'TRANSAMINASA, GLUTAMICO OXALACETICA (GOT/AST)', ub: 2.0, alias: ['GOT', 'TGO', 'AST']),
    EntradaNomencladorBioq(codigo: '874', practica: 'TRANSAMINASA, GLUTAMICO PIRUVICA (GPT/AGT)', ub: 2.0, alias: ['GPT', 'TGP', 'ALT']),
    EntradaNomencladorBioq(codigo: '875', practica: 'TRANSFERRINA', ub: 6.0, alias: ['TRF']),
    EntradaNomencladorBioq(codigo: '876', practica: 'TRIGLICERIDOS (Tg)', ub: 2.5, alias: ['TG']),
    EntradaNomencladorBioq(codigo: '878', practica: 'TRIIODOTIRONINA TOTAL - T3', ub: 9.0, alias: ['T3']),
    EntradaNomencladorBioq(codigo: '880', practica: 'TROMBINA, TIEMPO DE', ub: 5.0, alias: ['TT']),
    EntradaNomencladorBioq(codigo: '887', practica: 'TROMBOPLASTINA, TIEMPO DE (KPTT/APTT/TTPC/KT)', ub: 3.0, alias: ['KPTT', 'APTT']),
    EntradaNomencladorBioq(codigo: '894', practica: 'TROPONINA', ub: 17.0),
    EntradaNomencladorBioq(codigo: '900', practica: 'UREA, urinaria', ub: 2.0),
    EntradaNomencladorBioq(codigo: '901', practica: 'UREA, CLEARENCE DE', ub: 7.0),
    EntradaNomencladorBioq(codigo: '902', practica: 'UREA, sérica', ub: 2.0, alias: ['UREMIA', 'UREA']),
    EntradaNomencladorBioq(codigo: '904', practica: 'ÚRICO, ÁCIDO - sérico', ub: 2.0, alias: ['AU', 'ACIDO URICO']),
    EntradaNomencladorBioq(codigo: '905', practica: 'ÚRICO, ÁCIDO - urinario', ub: 2.0, alias: ['AU U', 'URICOSURIA']),
    EntradaNomencladorBioq(codigo: '907', practica: 'UROCITOGRAMA', ub: 4.0),
    EntradaNomencladorBioq(codigo: '911', practica: 'UROCULTIVO (MODULO)', ub: 20.0),
    EntradaNomencladorBioq(codigo: '927', practica: 'VAGINAL, BALANCE DEL CONTENIDO (BACOVA)', ub: 6.0, alias: ['BACOVA']),
    EntradaNomencladorBioq(codigo: '931', practica: 'VAGINAL, EXUDADO FLUJO (Directo y Cultivo)', ub: 16.0),
    EntradaNomencladorBioq(codigo: '933', practica: 'VDRL/USR', ub: 4.0, alias: ['VDRL', 'SIFILIS']),
    EntradaNomencladorBioq(codigo: '937', practica: 'VITAMINA A', ub: 34.0, alias: ['VIT A']),
    EntradaNomencladorBioq(codigo: '938', practica: 'VITAMINA B12', ub: 15.0, alias: ['VIT B12', 'B12']),
    EntradaNomencladorBioq(codigo: '939', practica: 'VITAMINA E', ub: 34.0, alias: ['VIT E']),
    EntradaNomencladorBioq(codigo: '982', practica: 'ZINC (Zn) - sérico', ub: 20.0, alias: ['ZN']),
    EntradaNomencladorBioq(codigo: '1000', practica: 'ANTIGENO PROSTATICO ESPECÍFICO TOTAL - PSA-t', ub: 16.0, alias: ['PSA', 'PSA-T']),
    EntradaNomencladorBioq(codigo: '1025', practica: 'CITOMEGALOVIRUS, Ac. IgG Anti- (CMV-IgG)', ub: 15.0, alias: ['CMV IGG']),
    EntradaNomencladorBioq(codigo: '1030', practica: 'CITOMEGALOVIRUS, Ac. IgM Anti- (CMV-IgM)', ub: 20.0, alias: ['CMV IGM']),
    EntradaNomencladorBioq(codigo: '1035', practica: 'COLESTEROL HDL (HDL-C)', ub: 3.0, alias: ['HDL']),
    EntradaNomencladorBioq(codigo: '1040', practica: 'COLESTEROL LDL (LDL-C)', ub: 4.5, alias: ['LDL']),
    EntradaNomencladorBioq(codigo: '1045', practica: 'CREATINFOSFOQUINASA, ISOENZIMA MB (CKMB / CPKMB)', ub: 10.0, alias: ['CK-MB', 'CKMB']),
    EntradaNomencladorBioq(codigo: '1062', practica: 'FERRITINA', ub: 15.0),
    EntradaNomencladorBioq(codigo: '1070', practica: 'HEMOGLOBINA GLICOSILADA (Hb A1C)', ub: 15.0, alias: ['HBA1C', 'GLICOSILADA']),
    EntradaNomencladorBioq(codigo: '1075', practica: 'HEPATITIS A, Ac. IgM Anti- (HAV IgM)', ub: 15.0, alias: ['HAV IGM']),
    EntradaNomencladorBioq(codigo: '1080', practica: 'HEPATITIS B, AC. Anti- "Core" IgG (HBc -IgG)', ub: 15.0, alias: ['CORE']),
    EntradaNomencladorBioq(codigo: '1086', practica: 'HEPATITIS B, Antígeno de Superficie (Ag.HBs)', ub: 12.0, alias: ['AG HBS']),
    EntradaNomencladorBioq(codigo: '1090', practica: 'HEPATITIS B, Ac. de Superficie Anti- (HBsAc)', ub: 20.0, alias: ['AC HBS']),
    EntradaNomencladorBioq(codigo: '1095', practica: 'HEPATITIS C, Ac. IgG Anti- (HCV Ac IgG)', ub: 20.0, alias: ['HCV']),
    EntradaNomencladorBioq(codigo: '1130', practica: 'MICROALBUMINURIA / ALBUMINA URINARIA', ub: 12.5, alias: ['MAL']),
    EntradaNomencladorBioq(codigo: '1145', practica: 'RUBEOLA, Ac. IgG Anti-', ub: 15.0, alias: ['RUBEOLA IGG']),
    EntradaNomencladorBioq(codigo: '1150', practica: 'RUBEOLA, Ac. IgM Anti-', ub: 15.0, alias: ['RUBEOLA IGM']),
    EntradaNomencladorBioq(codigo: '1170', practica: 'SUBUNIDAD BETA de GONADOTROFINA CORIONICA (cualitativa) - HCG o B-HCG - Sub β', ub: 8.0, alias: ['HCG', 'BHCG', 'SUB BETA']),
    EntradaNomencladorBioq(codigo: '1175', practica: 'SUBUNIDAD BETA de GONADOTROFINA CORIONICA (cuantitativa) - HCG o B-HCG - Sub β', ub: 14.0),
    EntradaNomencladorBioq(codigo: '1192', practica: 'TRANSGLUTAMINASA, Ac. IgA Anti- (TGA)', ub: 23.0, alias: ['TGA', 'CELIAQUIA']),
    EntradaNomencladorBioq(codigo: '1193', practica: 'TRANSGLUTAMINASA, Ac. IgG Anti- (TGG)', ub: 23.0, alias: ['TGG']),
    EntradaNomencladorBioq(codigo: '8298', practica: 'PERFIL LIPÍDICO', ub: 13.0, alias: ['LIPIDOGRAMA']),
    EntradaNomencladorBioq(codigo: '9909', practica: 'VITAMINA D2 + D3 (ERGOCALCIFEROL + 25-HIDROXICALCIFEROL O COLECALCIFEROL)', ub: 32.0, alias: ['VIT D', 'VITAMINA D']),
    EntradaNomencladorBioq(codigo: '9913', practica: 'VITAMINA D3 (25-HIDROXICALCIFEROL O COLECALCIFEROL)', ub: 32.0, alias: ['VIT D3', '25 OH VIT D']),
  ];

  static EntradaNomencladorBioq? buscarPorCodigo(String codigo) {
    final limpio = codigo.trim();
    if (limpio.isEmpty) return null;
    for (final e in todas) {
      if (e.codigo == limpio) return e;
    }
    return null;
  }

  static EntradaNomencladorBioq? buscarPorNombre(String nombre) {
    final q = nombre.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final e in todas) {
      if (e.practica.toLowerCase() == q) return e;
      for (final a in e.alias) {
        if (a.toLowerCase() == q) return e;
      }
    }
    return null;
  }
}
