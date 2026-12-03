function(configure)
  block()
    foreach(target IN ITEMS app)
      while(ENABLE_BUILD)
        if(BUILD_APPS)
          message(STATUS "Building apps")
        elseif(
          BUILD_TESTS
        )
          add_executable(
            ${target}
            app.c
          )
        else()
          message(STATUS "No targets")
        endif()
        break()
      endwhile()
    endforeach()
  endblock()
endfunction()

macro(status)
  message(STATUS "Ready")
endmacro()
