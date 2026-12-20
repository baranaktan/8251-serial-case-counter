;---------------------------------------------------------------------
; 8251 USART ile karakter alma ve gonderme
; Birinci terminalden gelen karakterlerde buyuk ve kucuk harfler ayri
; sayilir. '6' karakteri geldiginde ikinci terminale B..K.. biciminde
; sonuc gonderilir ve sayaclar sifirlanarak yeni alima gecilir.
;---------------------------------------------------------------------

DATAP   EQU 0161H               ; 8251 data portu
KONTROL EQU 0163H               ; 8251 control/status portu
BITIS   EQU '6'                 ; alimi bitiren karakter

STSG    SEGMENT PARA STACK 'STACK'
        DW 32 DUP(?)
STSG    ENDS

DTSG    SEGMENT PARA 'DATA'
BUYUK   DB 0                    ; buyuk harf sayaci
KUCUK   DB 0                    ; kucuk harf sayaci
DTSG    ENDS

CDSG    SEGMENT PARA 'CODE'
        ASSUME CS:CDSG, DS:DTSG, SS:STSG

ANA     PROC FAR
        PUSH DS
        XOR AX, AX
        PUSH AX
        MOV AX, DTSG
        MOV DS, AX

; 8251 baslangic ayarlari
        MOV DX, KONTROL         ; adres 0FFH'den buyuk, DX ile erisiliyor
        MOV AL, 01001101B       ; mod: 1 stop, parity yok, 8 bit, x1
        OUT DX, AL
        MOV AL, 01000000B       ; komut: internal reset
        OUT DX, AL
        MOV AL, 01001101B       ; reset sonrasi mod kelimesi
        OUT DX, AL
        MOV AL, 00010101B       ; komut: ER, RxE ve TxEN aktif
        OUT DX, AL

; her yeni alimin basinda sayaclar sifirlanir
YENI:   MOV BUYUK, 0
        MOV KUCUK, 0

; RxRDY biti 1 olana kadar status okunur
OKU:    MOV DX, KONTROL
RXBEK:  IN AL, DX
        TEST AL, 02H            ; RxRDY (bit 1)
        JZ RXBEK
        MOV DX, DATAP
        IN AL, DX               ; gelen karakter
        SHR AL, 1               ; simulasyon modelinden gelen kayma

        CMP AL, BITIS           ; bitis karakteri ise sonuc yazdirilir
        JE YAZ

        CMP AL, 'A'             ; 'A' altindaki karakterler harf degil
        JB OKU
        CMP AL, 'Z'
        JA KUCUKMU
        INC BUYUK               ; A-Z araligi
        JMP OKU

KUCUKMU:
        CMP AL, 'a'             ; 'Z' ile 'a' arasindaki semboller atlanir
        JB OKU
        CMP AL, 'z'
        JA OKU
        INC KUCUK               ; a-z araligi
        JMP OKU

; sonuc: 'B' + buyuk harf sayisi, 'K' + kucuk harf sayisi
YAZ:    MOV AL, 'B'
        CALL GONDER
        MOV AL, BUYUK
        CALL SAYIYAZ
        MOV AL, 'K'
        CALL GONDER
        MOV AL, KUCUK
        CALL SAYIYAZ
        JMP YENI
ANA     ENDP

;---------------------------------------------------------------------
; GONDER: AL'deki karakter TxRDY beklendikten sonra data portuna
; yazilir. AX ve DX korunur.
;---------------------------------------------------------------------
GONDER  PROC NEAR
        PUSH DX
        PUSH AX
        MOV DX, KONTROL
TXBEK:  IN AL, DX
        TEST AL, 01H            ; TxRDY (bit 0)
        JZ TXBEK
        POP AX
        MOV DX, DATAP
        OUT DX, AL
        POP DX
        RET
GONDER  ENDP

;---------------------------------------------------------------------
; SAYIYAZ: AL'deki 0-99 arasi sayi iki haneli onluk olarak gonderilir
; (3 -> "03", 12 -> "12").
;---------------------------------------------------------------------
SAYIYAZ PROC NEAR
        PUSH CX
        XOR AH, AH
        MOV CL, 10
        DIV CL                  ; AL = onlar, AH = birler basamagi
        ADD AL, '0'
        CALL GONDER
        MOV AL, AH
        ADD AL, '0'
        CALL GONDER
        POP CX
        RET
SAYIYAZ ENDP

CDSG    ENDS
        END ANA
