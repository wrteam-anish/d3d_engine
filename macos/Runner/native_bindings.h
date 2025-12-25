#ifndef native_bindings_h
#define native_bindings_h

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

// Rendering commands
void native_clear_color(float r, float g, float b, float a);
void native_draw_triangle(float* vertices, int vertex_count, float* colors, int color_count);
void native_present(void);

// Renderer lifecycle
void native_init_renderer(void* metal_view);
void native_cleanup_renderer(void);

#ifdef __cplusplus
}
#endif

#endif
