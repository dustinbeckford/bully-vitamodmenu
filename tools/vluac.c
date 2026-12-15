#include <stdio.h>
#include "lua.h"
#include "lauxlib.h"
#include "lualib.h"
#include "lfunc.h"
#include "lobject.h"
#include "lstate.h"
#include "lundump.h"
static int w(lua_State*L,const void*p,size_t n,void*u){(void)L;return fwrite(p,n,1,(FILE*)u)!=1&&n;}
/* vluac in.lua out.lur   |  vluac -r script.lua (run, for tests) */
int main(int c,char**v){lua_State*L=lua_open();FILE*f;const char*run=c>2&&v[1][0]=='-'?v[2]:0;
 if(run){luaopen_base(L);luaopen_table(L);luaopen_string(L);luaopen_math(L);luaopen_io(L);luaopen_debug(L);lua_settop(L,0);
  if(luaL_loadfile(L,run)||lua_pcall(L,0,0,0)){fprintf(stderr,"%s\n",lua_tostring(L,-1));return 1;}return 0;}
 if(luaL_loadfile(L,v[1])){fprintf(stderr,"%s\n",lua_tostring(L,-1));return 1;}
 f=fopen(v[2],"wb");luaU_dump(L,clvalue(L->top-1)->l.p,w,f);fclose(f);return 0;}
