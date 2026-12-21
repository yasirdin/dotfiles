" Replaces the built-in "|"-separated syntax; matches the layout from lua/quickfix.lua
if exists("b:current_syntax")
  finish
endif

syn match qfFileName "^.\{-}\ze\s\{2,}\d\+:" nextgroup=qfLineNr skipwhite
syn match qfLineNr   "^\d\+:\d*"            nextgroup=@qfType skipwhite
syn match qfLineNr   "\d\+:\d*" contained   nextgroup=@qfType skipwhite

syn keyword qfError   error   contained
syn keyword qfWarning warning contained
syn keyword qfInfo    info    contained
syn keyword qfNote    note hint contained
syn cluster qfType contains=qfError,qfWarning,qfInfo,qfNote

hi def link qfFileName Directory
hi def link qfLineNr   LineNr
hi def link qfError    DiagnosticError
hi def link qfWarning  DiagnosticWarn
hi def link qfInfo     DiagnosticInfo
hi def link qfNote     DiagnosticHint

let b:current_syntax = "qf"
