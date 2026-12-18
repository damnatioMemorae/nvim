;extends

([
        (atx_h1_marker)
        (atx_h2_marker)
        (atx_h3_marker)
        (atx_h4_marker)
        (atx_h5_marker)
        (atx_h6_marker)
] @conceal (#set! conceal ""))

; (((list_item
;         (list_marker_minus)
;         (paragraph
;                 (inline
;                 (inline)))) "ERROR" @error) (#set! priority 130))

(((language) @conceal) (#set! conceal " "))
; (((task_list_marker_unchecked) @conceal.unchecked) (#set! conceal "o"))
; (((task_list_marker_checked) @conceal.checked) (#set! conceal "x"))
