// The work of the installer, free of any screen code. Each step returns 0, or a message saying what went wrong
// ("~...": only a remark, carry on).
#pragma once
#define DATA   "ux0:data/Bully"
#define OBB    DATA "/Android/patch.obb"
#define SDIR   DATA "/BullyOrig/Scripts"
#define PLUGIN "ur0:tai/bmoverlay.suprx"
const char *step_check(void);
const char *step_backup(void);
const char *step_scripts(void);
const char *step_map(void);
const char *step_picture(void);
const char *step_plugin(void);
const char *step_config(void);
const char *undo_scripts(void);
const char *undo_config(void);
int installed(void);
