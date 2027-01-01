" Vim syntax file
" Language: pnach (PCSX2 のパッチ / チートファイル)
"
" Neovim は runtimepath から、Vim は .vimrc の autocmd から読む。両方で使うので
" Lua ではなく Vim script で書く。
"
" 規則は PCSX2 本体のパーサ (pcsx2/Patch.cpp) に合わせてある。PCSX2 が
" 読み込みエラーにする値は Error で表示する。

if exists('b:current_syntax')
    finish
endif

let s:cpo_save = &cpo
set cpo&vim

" キーは大文字小文字を区別して比較される (Patch= は黙って無視される)
syn case match

" コメントは // だけで、行のどこにあってもそこから先が捨てられる。
" ; はコメントではない。description の URL も // 以降は消えるので、
" コメント色になるのが正しい。
syn keyword pnachTodo contained TODO FIXME XXX NOTE
syn match pnachComment "//.*$" contains=pnachTodo,@Spell

syn match pnachSection "^\s*\[\%(\%(//\)\@!.\)\+\]\ze\s*\%(//.*\)\=$"

" ---- 自由文のキー ----
syn match pnachTextKey "^\s*\%(gametitle\|comment\|author\|description\)\ze\s*=" nextgroup=pnachTextEq skipwhite
syn match pnachTextEq contained "=" nextgroup=pnachText skipwhite
syn match pnachText contained "\%(\%(//\)\@!.\)\+" contains=@Spell

" ---- patch=place,cpu,address,type,value ----
" 同じ位置で複数の match が当たると後に定義した方が勝つ。各フィールドは
" エラーを先に、正しい値を後に定義する。
syn match pnachPatchKey "^\s*patch\ze\s*=" nextgroup=pnachPatchEq skipwhite
syn match pnachPatchEq contained "=" nextgroup=pnachPlaceError,pnachPlace skipwhite

syn match pnachPlaceError contained ",\|[^, \t][^,]\{-}\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma1 skipwhite
syn match pnachPlace contained "[0-3]\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma1 skipwhite
syn match pnachComma1 contained "," nextgroup=pnachCpuError,pnachCpu skipwhite

syn match pnachCpuError contained ",\|[^, \t][^,]\{-}\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma2 skipwhite
syn match pnachCpu contained "\%(EE\|IOP\)\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma2 skipwhite
syn match pnachComma2 contained "," nextgroup=pnachAddressError,pnachAddress skipwhite

syn match pnachAddressError contained ",\|[^, \t][^,]\{-}\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma3 skipwhite
syn match pnachAddress contained "0*\x\{1,8}\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma3 skipwhite
syn match pnachComma3 contained "," nextgroup=pnachTypeError,pnachType,pnachTypeBytes skipwhite

syn match pnachTypeError contained ",\|[^, \t][^,]\{-}\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma4 skipwhite
syn match pnachType contained "\%(byte\|short\|word\|double\|extended\|beshort\|beword\|bedouble\)\ze\s*\%(,\|//\|$\)" nextgroup=pnachComma4 skipwhite
syn match pnachComma4 contained "," nextgroup=pnachValueError,pnachValue skipwhite
" bytes だけは任意長のバイト列 (16 進 2 桁単位) を取る
syn match pnachTypeBytes contained "bytes\ze\s*\%(,\|//\|$\)" nextgroup=pnachCommaBytes skipwhite
syn match pnachCommaBytes contained "," nextgroup=pnachValueError,pnachValueBytes skipwhite

" フィールドが多すぎる行もエラーになるので、値だけは行末かコメントまでを見る
syn match pnachValueError contained "\%(//\)\@!\S.\{-}\ze\s*\%(//\|$\)"
syn match pnachValue contained "0*\x\{1,16}\ze\s*\%(//\|$\)"
syn match pnachValueBytes contained "\%(\x\x\)\+\ze\s*\%(//\|$\)"

" ---- dpatch=0,パターン数,置換数,(offset,value)... ----
syn match pnachPatchKey "^\s*dpatch\ze\s*=" nextgroup=pnachDpatchEq skipwhite
syn match pnachDpatchEq contained "=" nextgroup=pnachDpatchError,pnachDpatchVersion skipwhite
syn match pnachDpatchError contained ",\|[^, \t][^,]\{-}\ze\s*\%(,\|//\|$\)" nextgroup=pnachDpatchComma skipwhite
syn match pnachDpatchVersion contained "0\+\ze\s*\%(,\|//\|$\)" nextgroup=pnachDpatchComma skipwhite
syn match pnachDpatchComma contained "," nextgroup=pnachDpatchError,pnachDpatchValue skipwhite
syn match pnachDpatchValue contained "0*\x\{1,8}\ze\s*\%(,\|//\|$\)" nextgroup=pnachDpatchComma skipwhite

" ---- GS の上書き ----
syn match pnachSettingKey "^\s*\%(gsaspectratio\|gsinterlacemode\)\ze\s*=" nextgroup=pnachSettingEq skipwhite
syn match pnachSettingEq contained "=" nextgroup=pnachSettingValue skipwhite
syn match pnachSettingValue contained "\d\+\%(\s*:\s*\d\+\)\="

hi def link pnachTodo Todo
hi def link pnachComment Comment
hi def link pnachSection Title
hi def link pnachTextKey Keyword
hi def link pnachPatchKey Statement
hi def link pnachSettingKey Keyword
hi def link pnachText String

hi def link pnachTextEq Operator
hi def link pnachPatchEq Operator
hi def link pnachDpatchEq Operator
hi def link pnachSettingEq Operator
hi def link pnachComma1 Delimiter
hi def link pnachComma2 Delimiter
hi def link pnachComma3 Delimiter
hi def link pnachComma4 Delimiter
hi def link pnachCommaBytes Delimiter
hi def link pnachDpatchComma Delimiter

hi def link pnachPlace Constant
hi def link pnachCpu Type
hi def link pnachAddress Identifier
hi def link pnachType StorageClass
hi def link pnachTypeBytes StorageClass
hi def link pnachValue Number
hi def link pnachValueBytes Number
hi def link pnachDpatchVersion Constant
hi def link pnachDpatchValue Number
hi def link pnachSettingValue Number

hi def link pnachPlaceError Error
hi def link pnachCpuError Error
hi def link pnachAddressError Error
hi def link pnachTypeError Error
hi def link pnachValueError Error
hi def link pnachDpatchError Error

let b:current_syntax = 'pnach'

let &cpo = s:cpo_save
unlet s:cpo_save
