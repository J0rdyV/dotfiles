" git_line_nr_diff_highlight.vim ----------------------------------------------
" Highlight changed lines’ numbers (ctermfg = 15) without external plugins.
if exists('g:loaded_git_line_nr_diff_highlight') | finish | endif
let g:loaded_git_line_nr_diff_highlight = 1

" 1. Highlight group & sign definition {{{1
highlight default GitChangeLineNr ctermfg=15 gui=NONE
sign define GitChangeLineNr numhl=GitChangeLineNr
" }}}1

" 2. Helpers {{{1
" Return the first parent directory that contains a .git folder.
function! s:git_root(path) abort
  let l:dir = a:path
  while !empty(l:dir)
    if isdirectory(l:dir . '/.git')
      return l:dir
    endif
    let l:parent = fnamemodify(l:dir, ':h')
    if l:parent ==# l:dir | break | endif
    let l:dir = l:parent
  endwhile
  return ''
endfunction

" Parse `git diff -U0` output and return a list of *new-file* line numbers
" that are added/modified.
function! s:changed_lines(bufpath) abort
  let l:root = s:git_root(a:bufpath)
  if empty(l:root) | return [] | endif

  " Run the diff against HEAD with zero context for speed.
  let l:rel  = fnamemodify(a:bufpath, ':~:.')
  let l:cmd  = printf('git -C %s diff --no-color -U0 -- "%s"',
        \ shellescape(l:root), shellescape(l:rel))
  let l:diff = systemlist(l:cmd)
  if v:shell_error | return [] | endif

  let l:lines = []
  for l in l:diff
    " Look for @@ -old,count +new,count @@
    if l =~# '^@@'
      let l:start = matchstr(l, '+\zs\d\+\ze')
      if empty(l:start) | continue | endif
      let l:count = matchstr(l, '+\d\+,\zs\d\+\ze')
      if empty(l:count) | let l:count = 1 | endif
      for i in range(0, str2nr(l:count) - 1)
        call add(l:lines, str2nr(l:start) + i)
      endfor
    endif
  endfor
  return l:lines
endfunction
" }}}1

" 3. Core updater {{{1
function! s:update_signs() abort
  if &buftype !=# '' | return | endif " Skip help/NERDTree/etc.
  let l:buf = bufnr('%')
  execute 'sign unplace * buffer=' . l:buf

  let l:changed = s:changed_lines(expand('%:p'))
  let l:id = 2000
  for lnum in l:changed
    execute printf('sign place %d line=%d name=GitChangeLineNr buffer=%d',
          \ l:id, lnum, l:buf)
    let l:id += 1
  endfor
endfunction
" }}}1

" 4. Auto-update triggers {{{1
augroup GitLineNrDiffHighlight
  autocmd!
  autocmd BufEnter,BufWritePost,FocusGained * call s:update_signs()
augroup END
" }}}1
" ----------------------------------------------------------------------------- 
