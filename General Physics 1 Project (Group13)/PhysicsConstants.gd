extends Node

# ── 고정 파라미터 (논문 값) ──────────────────────────────
const G        := 9.8          # 중력가속도 [N/kg]
const K_SPRING := 2730.0       # 스프링 상수 [N/m]
const DX_I     := 0.023        # 스프링 초기 압축량 [m] (2.3 cm)
const DX_F     := 0.0          # 스프링 최종 위치 [m] (평형)
const F_FRICT  := 0.4          # 드라이버-케이싱 마찰력 [N]
const MD       := 0.041        # 드라이버+스프링 질량 [kg] (41 g)

# 줄 길이 (논문 미기재 → 실험 표준값 0.35 m)
const STRING_LENGTH : float = 0.7   # [m]

# ── 슬라이더 범위 ─────────────────────────────────────────
const MB_MIN := 0.0047         # 발사체 최소 질량 [kg] (목재 4.7 g)
const MB_MAX := 0.300          # 발사체 최대 질량 [kg] (300 g)
const MC_MIN := 0.029          # 펜듈럼 최소 유효질량 [kg] (29 g)
const MC_MAX := 0.200          # 펜듈럼 최대 유효질량 [kg] (200 g)


## Stage 0→1: 스프링 에너지 → 발사체 초기속도 (Eq. 8 / Eq. 9 분자 기반)
## (1/2) k (Dxi² - Dxf²) - fd*Dx = (1/2)(mb + md) * v1²
static func calc_muzzle_velocity(mb: float) -> float:
	var spring_energy := 0.5 * K_SPRING * (DX_I * DX_I - DX_F * DX_F)
	var friction_work := F_FRICT * DX_I
	var net_energy    := spring_energy - friction_work
	if net_energy <= 0.0:
		return 0.0
	var v1 := sqrt(2.0 * net_energy / (mb + MD))
	return v1


## Stage 1→2: 완전 비탄성 충돌 (운동량 보존, Eq. 1)
## mb * v1 = (mb + mc) * v2
static func calc_post_collision_velocity(mb: float, mc: float, v1: float) -> float:
	return mb * v1 / (mb + mc)


## Stage 2→3: 펜듈럼 스윙 최대 높이 (에너지 보존, Eq. 2)
## (1/2)(mb+mc)v2² = (mb+mc) g Dh
static func calc_delta_h(v2: float) -> float:
	return (v2 * v2) / (2.0 * G)


## 통합: mb, mc → Δh (Eq. 9 완전 계산)
static func full_calc(mb: float, mc: float) -> Dictionary:
	var v1  := calc_muzzle_velocity(mb)
	var v2  := calc_post_collision_velocity(mb, mc, v1)
	var dh  := calc_delta_h(v2)
	# 펜듈럼 최대 각도 (줄 길이 기준)
	var angle := 0.0
	if dh < STRING_LENGTH:
		angle = acos(1.0 - dh / STRING_LENGTH)
	else:
		angle = PI  # 360도 회전
	return {
		"v1": v1,
		"v2": v2,
		"delta_h": dh,
		"angle_rad": angle
	}


## 이론 곡선용: mb 배열 → Δh 배열 (그래프 플롯용)
static func theory_curve(mc: float, steps: int = 80) -> Array:
	var points := []
	for i in range(steps + 1):
		var mb := MB_MIN + (MB_MAX - MB_MIN) * float(i) / float(steps)
		var result := full_calc(mb, mc)
		points.append({"mb": mb * 1000.0, "dh": result["delta_h"] * 100.0})  # g, cm 단위
	return points


## 최적 발사체 질량 (Eq. 10)
static func optimal_mass(mc: float) -> float:
	return (mc + sqrt(mc * mc + 8.0 * mc * MD)) / 2.0
