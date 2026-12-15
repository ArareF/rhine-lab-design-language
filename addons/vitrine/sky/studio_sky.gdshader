// 影棚天空：上下渐变 + 三块柔光箱。只给环境光和反射用（背景模式是纯色），镜头里看不到。
// 柔光箱在反射里形成产品摄影那种长条高光。方位角 0° 指向 -Z（相机默认朝向），顺时针为正。
// 影棚函数和参数在 studio_env.gdshaderinc，玻璃珠透射看影棚时也引用它（同一份数据，F8）。
shader_type sky;

#include "res://addons/vitrine/sky/studio_env.gdshaderinc"

void sky() {
	COLOR = studio_radiance(EYEDIR);
}
