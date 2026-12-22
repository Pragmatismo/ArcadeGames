shader_type spatial;
render_mode unshaded, cull_disabled;
// Luke: his pipes glow, but his white bike stays white
#define COOK 0.0
#include "paint.gdshaderinc"
