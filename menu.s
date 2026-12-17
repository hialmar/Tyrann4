
;*********************************
;***         Main menu         ***
;*********************************
main_menu
	jsr $EC33					; passe en mode HIRES (ATMOS)
	lda #$0e
	sta $26a
	jsr swap_0p_97p 			; Sauve la page 0 (variables T4) en $9700-$97ff 
	jsr load_
	jsr $5200
	jsr swap_97p_0p				; restaure la page 0 (variables T4) de $9700-$97ff vers $0000	
	jsr $4500					; appel code mplayer on	
	jsr get_key
	lda #$00
	sta $bfda					; Efface le < > clignotant
	jsr eff_REC					; efface pour faire place au menu
	jsr aff_text				; affiche texte menu
	jsr menu_deroul_ch_act		; animation barre menu
;	jsr $4503					; appel code mplayer off
	stx $00						; passer variable au BASIC via $00
	rts
	
;-------------------- efface Rectangle dans écran HIRES  --------------
eff_REC
	ldx #$36		; 53 lignes (+1 pour boucler sur 0)
	lda #$58
	sta adr_h_t+1
	lda #$ab		; $AB59 adresses coins sup gauche
	sta adr_h_t+2
lp_x_t
	lda #$40		; espace "vide"
	ldy #$0d		; 12 colonnes (+1 pour boucler sur 0)
adr_h_t	
	sta $ab59,y
	dey
	bne adr_h_t
	jsr maj_adr_ecr			; increment partie haute adresse écran HIRES
	dex						; page suivante
	bne lp_x_t
	rts
;--------------------
maj_adr_ecr
	lda adr_h_t+1
	clc
	adc #$28
	sta adr_h_t+1
	bcc sk_carry
	inc adr_h_t+2
sk_carry
	rts
	
;***************************************************
;*** Routine affiche texte sur HIRES (une ligne) ***
;***     1ere partie (avant les sorts)    ***
;***************************************************
aff_text
	ldx #$00
lp_aff_txt		
	jsr ini_adr_txt
	jsr ini_adr_ecr
	JSR Ecr_LH		;SP écrit sur une ligne HIRES
	inx
	cpx #$0c		; 2  x	 6 options = 12
	bne lp_aff_txt
	rts
	
;--------------------
;Routine init adress message dans $21-$22		
ini_adr_txt
	txa
	pha
	lda ptr_dta_mnu,X
	sta $21					;$21 contient partie basse adresse texte
	inx
	lda ptr_dta_mnu,X
	sta $22					;$22 contient partie haute adresse texte
	pla
	tax
	rts
	
;--------------------
; Sous Routine init adresse écran dans $23-$24
ini_adr_ecr
	LDA dta_adr_txt,x
	STA $23					;$23-24 contient  adresse
	inx
	LDA dta_adr_txt,x		;début ligne HIRES des texte	
	STA $24
	rts

;---------------------------------------	
; Sous routine ecrit ligne de texte sur Hires
; Entrée :	$23-$24 contient adresse ecran début ligne (transférée en $25-26 en début routine)
Ecr_LH	
	txa
	pha
	LDX #$00
    STX $02E3	; n° jeu de caractères
loop_2  
	LDA $23
   	STA $25
    LDA $24
   	STA $26
    JSR Pr_ltr	;A=0 si fin ligne texte
   	BEQ out_2
	cmp #$20
	bpl j_Aff_Car
	jsr Aff_att
	jmp sk_Aff_Car
j_Aff_Car	
    JSR Aff_Car
sk_Aff_Car	
    INC $23
    BNE skip_2
    INC $24
skip_2
	JMP loop_2
out_2
	pla
	tax
	RTS

;------------------------------------------------
;Sous Routine prend lettre dans message
;Entrée :
;		$21-22 Contient  Adresse début message 
;Sortie : 	Code ASCII lettre dans A
;		$21-22 mis à jour
;		A contient #$00 si fin de ligne
;-----------------------------------------------
Pr_ltr
	LDY #$00
	LDA($21),Y
	Pha
	INC $21
	BNE out_1 	
	INC $22
out_1
	Pla
 	RTS 		;sortie avec A=0 si fin ligne
;------------------------------------------
;Sous Routine Affiche un caractère en HIRES
;Entrée:
;	A contient le code ascii du caractère
;	$25-$26 contient adresse octet écran
;	$2E3 n° jeu de caractères
;-------------------------------------------
Aff_Car	
	JSR Adr_car_tabl	;$F17E Adr car ds tab placé en $27-$28
	LDY#$00	 			;init compteur octets ( lignes masque graphique)
loop1
	STY $29	 			;sauvé en $29
	LDA($27),Y			;masque d’Yème ligne ->A
	ORA #$40			;force bit 6 à 1
	LDY #$00	
	STA($25),Y			;écrit Yè ligne à l’écran
	JSR adc_28 			;$F089 (+#28 à adresse écran)
	LDY $29				;récup valeur compteur
	INY					;masque suivant
	CPY #$08				;est-ce le 8éme ?
	BNE  loop1 			;sinon on continue
	RTS					;si oui, caractère affiché
	
;--------------------
;Sous routine cherche adresse carractère dans table		
Adr_car_tabl
		sta $27
		lda #$00
		sta $28
		txa
		pha
		ldx #$03
loop_car
		asl $27
		rol $28
		dex
		bne loop_car
		lda $2E3
		asl
		asl
		clc
		adc #$98
		clc
		adc $28
		sta $28
		pla
		tax
		rts

;--------------------		
; sous routine calcule adresse et masque du point au dessous du point courant

adc_28	
	clc
	lda $25
	adc #$28
	sta $25
	bcc no_ret
	inc $26
no_ret
	rts			

;---------------------------------------------	
;Sous Routine Affiche un attribut en HIRES
;Entrée:
;	A contient le code ascii de l'attribut
;	$25-$26 contient adresse octet écran
;---------------------------------------------
Aff_att
	LDY #$00	 		;init compteur octets ( lignes masque graphique)
loop_at
	STY $29	 			;sauvé en $29
	LDY #$00	
	STA($25),Y			;écrit Yè ligne à l’écran
	pha
	JSR adc_28 			;$F089 (+#28 à adresse écran)
	pla
	LDY$29				;récup valeur compteur
	INY					;masque suivant
	CPY #$08			;est-ce le 8éme ?
	BNE  loop_at 		;sinon on continue
	RTS					;si oui, caractère affiché


;------------ menu déroulant choix action -----
; sortie X pointe sur option choisie : 0 INTRO, 1 SAVED GAME....
menu_deroul_ch_act
	ldx #$00
chk_kbd
	lda $208
	cmp #$38
	bne chk_kbd
y_208	
	lda $208
	cmp #$38
	beq y_208
ckh_b4	
	cmp #$B4			; touche flêche vers le bas
	bne ckh_9c			; vers chk Arrow Up
	inx
	cpx #$05
	bne sens_vb
	ldx #$00
	jmp sens_vb
ckh_9c
	cmp #$9c			; touche flêche vers le haut
	bne chk_84m
	dex
	bpl sens_vh  
	ldx #$04			; 
	jmp sens_vh
chk_84m	
	cmp #$84		
	bne chk_kbd
	JMP fin_mnu_a
sens_vb					;Sens vers le Bas (test 1ère touche autorisée)
	jsr allum_vb
	cpx #$02
	bne skip_warn_1
	jsr txt_warn
skip_warn_1	
	cpx #$03
	bne skip_txt_nov_1
	jsr txt_novel
skip_txt_nov_1
	jmp chk_kbd	
sens_vh					;Sens vers le haut (test 2 ème touche autorisée)
	jsr allum_vh
	cpx #$02
	bne skip_warn_2
	jsr txt_warn
skip_warn_2	
	cpx #$01
	bne skip_txt_nov_2
	jsr txt_novel
skip_txt_nov_2	
	jmp chk_kbd
chk_84
	cmp #$84
	beq fin_mnu_a
	jmp chk_kbd
fin_mnu_a	
	rts
	
;-------------------
allum_vb
	txa
	pha
	asl
	tax
	lda dta_adr_attrib_mnu_vb,x
	sta $25
	inx
	lda dta_adr_attrib_mnu_vb,x	
	sta $26
	lda #$10
	jsr Aff_att
	pla
	tax
	pha
	tax
	inx
	txa
	asl
	tax
	lda dta_adr_attrib_mnu_vb,x
	sta $25
	inx
	lda dta_adr_attrib_mnu_vb,x	
	sta $26
	lda #$14
	jsr Aff_att
	pla
	tax
	rts
;-------------------
allum_vh
	txa
	pha
	asl
	tax
	lda dta_adr_attrib_mnu_vh,x
	sta $25
	inx
	lda dta_adr_attrib_mnu_vh,x	
	sta $26
	lda #$14
	jsr Aff_att
	pla
	tax
	pha
	inx
	txa
	asl
	tax
	lda dta_adr_attrib_mnu_vh,x
	sta $25
	inx
	lda dta_adr_attrib_mnu_vh,x	
	sta $26
	lda #$10
	jsr Aff_att
	pla
	tax
	rts	

;****************************************
;****     attend appuis sur espace    ***
;****************************************	
get_key
	lda $208
	cmp #$38
	bne get_key
w_esp	
	lda $208
	cmp #$84		; code espace
	bne w_esp
	rts

;*************************************
;  Routine swp $97 page to zero_page 
;     ($9700-$97FF ==> $00-$FF)
;*************************************
swap_97p_0p
	ldy #$FF
loop_97p
	lda$9700,y
	sta $00,Y
	dey
	bne loop_97p
	lda $9700
	sta $00
	rts	
;*************************************
;  Routine swp zero_page to $97 page 
;c   ($00-$FF ==> $9700-$97FF)
;*************************************
swap_0p_97p
	ldy #$FF
loop_zp
	lda$00,y
	sta $9700,Y
	dey
	bne loop_zp
	lda $00
	sta $9700
	rts
;***************************************
;  		Routine LOAD   image Intro
;***************************************

load_
    jsr $477 

	LDA $C009		; N° drive par défaut
	STA $C028		; dans préfixe deBUFFNOM (N° du drive)
	LDA #$00		; code pour ni ",V" ni ",N"
	STA $C04D		; dans VASALO0
	JSR nom_ds_buff	; Recopie le nom du portrait perso dans BUFFNOM
	JSR $E0E5		; Appel routine LOAD de SEDORIC
	jsr $477
	RTS

;-------------  image intro  ---------------
nom_ds_buff 

	LDX #$0B		;Nombre de lettres à transférer
loop_ndb	
	LDA image_titre,X	;Début boucle de transfert
	STA $C029,X		;Vers BUFFNOM en $C029
	DEX				;Décrémente le compteur de boucle
	BPL loop_ndb	;Boucle si pas fini
	RTS 		

	
;-----------  affiche warning new game  -----------	
txt_warn
	lda #$90
	sta adr_txt+1
	lda #$BF
	sta adr_txt+2
	lda #<dat_warn1
	sta Pr_ltr1+1
	lda #>dat_warn1
	sta Pr_ltr1+2
	jsr Ecr_LT
	rts

;-------------  affiche ADAPTED FROM  ---------------
txt_novel
	lda #$90
	sta adr_txt+1
	lda #$BF
	sta adr_txt+2
	lda #<dat_novel
	sta Pr_ltr1+1
	lda #>dat_novel
	sta Pr_ltr1+2
	jsr Ecr_LT
	rts

;-----------------------------------------
Ecr_LT
	txa
	pha
	ldy #$00
Pr_ltr1
	LDA $1111,Y		;A=0 si fin ligne texte
   	BEQ out_2_lt
adr_txt	
    sta $1111,y
	iny
	JMP Pr_ltr1
out_2_lt
	pla
	tax
	RTS


;*************************************************************	
;*******                 ZONE DATA                     *******
;;************************************************************	
		
image_titre	
	.asc "PTITRE1  BIN"
;-----------    Data ecran  camp (menu choix)     ------------

; dta textes choix actions

dta_intr
	.asc $14,$07,"  INTRO    ",$10,0
dta_saved
	.asc $10,$07,"SAVED GAME ",$10,0
dta_new_g
	.asc $10,$07," NEW GAME  ",$10,0
dta_new_t
	.asc $10,$07," NEW TEAM  ",$10,0
dta_quit
	.asc $10,$07,"   QUIT    ",$10,0
dat_sel_op1
	.asc $01,"Select option",0	

; data textes avertissement
dat_warn1
	.asc "YOU WILL LOOSE ALL EQUIPMENT,GOLD & XP",0
dat_novel
	.asc $03,"   ADAPTED FROM A NOVEL BY DENIS SOL   ",0
	
;-----------------------------	
ptr_dta_mnu
	.byt <dta_intr,>dta_intr,<dta_saved,>dta_saved,<dta_new_g,>dta_new_g,<dta_new_t,>dta_new_t,<dta_quit,>dta_quit
	.byt <dat_sel_op1,>dat_sel_op1
;ptr_warn	
;	.byt <dat_warn1,>dat_warn1
	
;-----------    Adresses écran  dta   ------------	
	
dta_adr_txt
	.byt $18,$aa,$98,$ac,$18,$af,$98,$b1,$18,$b4,$d7,$b7		 ; adresses textes  choix actions ecr HIRES
dta_adre_ecr_warn	
	.byt $91,$bf,$be,$bf										 ; adresse texte avertissement ecr TEXT
			
dta_adr_attrib_mnu_vb
	.byt $18,$b4,$18,$aa,$98,$ac,$18,$af,$98,$b1,$18,$b4 		; adresses successives couleur fond noir/bleu direction vers le bas
dta_adr_attrib_mnu_vh
	.byt $18,$aa,$98,$ac,$18,$af,$98,$b1,$18,$b4,$18,$aa		; adresses successives couleur fond noir/bleu direction vers le haut

