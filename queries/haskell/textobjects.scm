;extends

(apply function: (variable) @call.caller)

(bind name: (variable) @assignment.lhs)
(signature name: (_) @assignment.outer)
(type_synonym type: (name) @assignment.outer)
(function name: (_) @function.name)
((lambda) @function.name)

(signature type: (function parameter: (_) @parameter.inner))
(arithmetic_sequence from: (_) @parameter.inner)
(arithmetic_sequence step: (_) @parameter.inner)
(list element: (_) @parameter.inner)
(patterns (_) @parameter.inner)
(apply argument: (_) @parameter.inner)
(function result: (_) @parameter.inner)
(function parameter: (name) @parameter.inner)
(alternative pattern: (_) @key.inner)
(alternatives alternative: (_) @key.outer)
