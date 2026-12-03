function! Greet() abort
  for name in ['world']
    while 1
      try
        if empty(name)
          break
        elseif name ==# 'world'
          let greet = {n ->
                \ 'hello ' .. n}
          echo greet(name)
          let farewell =<< trim GREETING
            goodbye world
          GREETING
          echo farewell[0]
        else
          echo 'hello'
        endif
      catch
        echo v:exception
      finally
        let done = 1
      endtry
      break
    endwhile
  endfor
endfunction

let greetings = {
      \ 'names': [
      \   'world',
      \   'moon',
      \ ],
      \ }
let options = #{
      \ loud: v:false,
      \ }
