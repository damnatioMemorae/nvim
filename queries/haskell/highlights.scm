;extends

((lambda "\\" @function) (#set! conceal "λ"))
(bind name: (variable) @variable (#set! priority 130))
(signature name: (_) @type (#set! priority 130))
(function arrow: "→" @operator (#set! priority 130))
