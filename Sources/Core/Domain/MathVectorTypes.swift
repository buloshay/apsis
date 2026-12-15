import Foundation

/// 【职责说明】：表示二维欧几里得向量或平面坐标，用于天球投影、潮汐矢量场与光学点列图计算。
/// 【设计模式】：不可变值对象（Immutable Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与数值稳定性原则，全量支持 `Sendable` 与 `Codable`。
public struct Vector2D: Sendable, Codable, Equatable, Hashable {
    /// X 轴分量。
    public var x: Double
    /// Y 轴分量。
    public var y: Double

    /// 零向量 `(0, 0)`。
    public static let zero = Vector2D(x: 0.0, y: 0.0)
    /// X 轴单位向量 `(1, 0)`。
    public static let unitX = Vector2D(x: 1.0, y: 0.0)
    /// Y 轴单位向量 `(0, 1)`。
    public static let unitY = Vector2D(x: 0.0, y: 1.0)

    /// 【业务意图】：构造二维向量。
    /// 【边界条件】：无特殊约束，支持任意有限浮点数值。
    /// 【副作用说明】：无。
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    /// 欧氏模长的平方，避免不必要的开方运算。
    public var magnitudeSquared: Double {
        x * x + y * y
    }

    /// 欧氏模长（使用 `hypot` 防止中间平方溢出）。
    public var magnitude: Double {
        hypot(x, y)
    }

    /// 逆时针旋转 90° 的正交法向量 `(-y, x)`。
    public var perpendicular: Vector2D {
        Vector2D(x: -y, y: x)
    }

    /// 极角（弧度，范围 `[-π, π]`）。
    public var angleRadians: Double {
        atan2(y, x)
    }

    /// 返回单位方向向量；当模长接近零时安全返回 `.zero`。
    public var normalized: Vector2D {
        let len = magnitude
        guard len > 1e-15 else { return .zero }
        return Vector2D(x: x / len, y: y / len)
    }

    /// 检验两个分量是否均为有限实数。
    public var isFinite: Bool {
        x.isFinite && y.isFinite
    }

    /// 【业务意图】：计算二维点积。
    /// 【边界条件】：纯代数运算。
    /// 【副作用说明】：无。
    public func dot(_ other: Vector2D) -> Double {
        x * other.x + y * other.y
    }

    /// 【业务意图】：计算扩展至三维后的 Z 分量叉积（有向面积）。
    /// 【边界条件】：纯代数运算。
    /// 【副作用说明】：无。
    public func crossZ(_ other: Vector2D) -> Double {
        x * other.y - y * other.x
    }

    /// 【业务意图】：计算两点间的欧氏距离。
    /// 【边界条件】：使用 `hypot` 保障大尺度与微尺度数值精度。
    /// 【副作用说明】：无。
    public func distance(to other: Vector2D) -> Double {
        hypot(other.x - x, other.y - y)
    }

    /// 【业务意图】：绕原点逆时针旋转指定弧度角。
    /// 【边界条件】：支持任意角度弧度值。
    /// 【副作用说明】：无。
    public func rotated(byRadians radians: Double) -> Vector2D {
        let c = cos(radians)
        let s = sin(radians)
        return Vector2D(x: x * c - y * s, y: x * s + y * c)
    }

    /// 【业务意图】：计算从当前向量到目标向量的有向夹角（弧度，范围 `[-π, π]`）。
    /// 【边界条件】：任一向量为零向量时返回 `0.0`。
    /// 【副作用说明】：无。
    public func signedAngle(to other: Vector2D) -> Double {
        guard magnitudeSquared > 1e-30 && other.magnitudeSquared > 1e-30 else { return 0.0 }
        return atan2(crossZ(other), dot(other))
    }

    /// 【业务意图】：线性插值计算。
    /// 【边界条件】：不主动裁剪 `t`，支持外推；调用方如需限制需自行钳制。
    /// 【副作用说明】：无。
    public func lerp(to other: Vector2D, t: Double) -> Vector2D {
        Vector2D(
            x: x + (other.x - x) * t,
            y: y + (other.y - y) * t
        )
    }

    /// 【业务意图】：将当前向量正交投影到目标基向量方向上。
    /// 【边界条件】：目标向量模长过小时返回 `.zero`。
    /// 【副作用说明】：无。
    public func projected(onto target: Vector2D) -> Vector2D {
        let denom = target.magnitudeSquared
        guard denom > 1e-30 else { return .zero }
        return target * (dot(target) / denom)
    }

    /// 向量加法运算符。
    public static func + (lhs: Vector2D, rhs: Vector2D) -> Vector2D {
        Vector2D(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }

    /// 向量减法运算符。
    public static func - (lhs: Vector2D, rhs: Vector2D) -> Vector2D {
        Vector2D(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
    }

    /// 一元取反运算符。
    public static prefix func - (value: Vector2D) -> Vector2D {
        Vector2D(x: -value.x, y: -value.y)
    }

    /// 向量与标量右乘。
    public static func * (lhs: Vector2D, rhs: Double) -> Vector2D {
        Vector2D(x: lhs.x * rhs, y: lhs.y * rhs)
    }

    /// 标量与向量左乘。
    public static func * (lhs: Double, rhs: Vector2D) -> Vector2D {
        Vector2D(x: lhs * rhs.x, y: lhs * rhs.y)
    }

    /// 向量标量除法（除数为零时返回 `.zero` 以防 NaN 扩散）。
    public static func / (lhs: Vector2D, rhs: Double) -> Vector2D {
        guard abs(rhs) > 1e-18 else { return .zero }
        return Vector2D(x: lhs.x / rhs, y: lhs.y / rhs)
    }
}

/// 【职责说明】：表示三维笛卡尔向量，支撑轨道力学牛顿/辛积分、日地几何变换与三维光线追迹。
/// 【设计模式】：不可变值对象（Immutable Value Object）。
/// 【设计原则】：遵循单一职责原则(SRP)与物理矢量代数不变性。
public struct Vector3D: Sendable, Codable, Equatable, Hashable {
    /// X 轴分量。
    public var x: Double
    /// Y 轴分量。
    public var y: Double
    /// Z 轴分量。
    public var z: Double

    /// 三维零向量 `(0, 0, 0)`。
    public static let zero = Vector3D(x: 0.0, y: 0.0, z: 0.0)
    /// X 轴基向量 `(1, 0, 0)`。
    public static let unitX = Vector3D(x: 1.0, y: 0.0, z: 0.0)
    /// Y 轴基向量 `(0, 1, 0)`。
    public static let unitY = Vector3D(x: 0.0, y: 1.0, z: 0.0)
    /// Z 轴基向量 `(0, 0, 1)`。
    public static let unitZ = Vector3D(x: 0.0, y: 0.0, z: 1.0)

    /// 【业务意图】：构造三维笛卡尔向量。
    /// 【边界条件】：支持任意双精度浮点值。
    /// 【副作用说明】：无。
    public init(x: Double, y: Double, z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    /// 模长平方 $x^2 + y^2 + z^2$。
    public var magnitudeSquared: Double {
        x * x + y * y + z * z
    }

    /// 通过缩放极值防溢出的三维欧氏模长。
    public var magnitude: Double {
        let maxAbs = max(abs(x), abs(y), abs(z))
        guard maxAbs > 0 else { return 0.0 }
        let sx = x / maxAbs
        let sy = y / maxAbs
        let sz = z / maxAbs
        return maxAbs * sqrt(sx * sx + sy * sy + sz * sz)
    }

    /// 返回归一化单位向量；接近零向量时返回 `.zero`。
    public var normalized: Vector3D {
        let len = magnitude
        guard len > 1e-15 else { return .zero }
        return Vector3D(x: x / len, y: y / len, z: z / len)
    }

    /// 投影到 XY 平面生成二维向量。
    public var xy: Vector2D {
        Vector2D(x: x, y: y)
    }

    /// 校验三分量是否均为有限数。
    public var isFinite: Bool {
        x.isFinite && y.isFinite && z.isFinite
    }

    /// 【业务意图】：计算三维向量点积。
    /// 【边界条件】：纯代数运算。
    /// 【副作用说明】：无。
    public func dot(_ other: Vector3D) -> Double {
        x * other.x + y * other.y + z * other.z
    }

    /// 【业务意图】：计算右手系三维向量叉积 $\mathbf{a} \times \mathbf{b}$。
    /// 【边界条件】：共线向量叉积为零向量。
    /// 【副作用说明】：无。
    public func cross(_ other: Vector3D) -> Vector3D {
        Vector3D(
            x: y * other.z - z * other.y,
            y: z * other.x - x * other.z,
            z: x * other.y - y * other.x
        )
    }

    /// 【业务意图】：计算两三维点的空间直线距离。
    /// 【边界条件】：纯运算。
    /// 【副作用说明】：无。
    public func distance(to other: Vector3D) -> Double {
        (other - self).magnitude
    }

    /// 【业务意图】：线性插值。
    /// 【边界条件】：支持任意插值系数 `t`。
    /// 【副作用说明】：无。
    public func lerp(to other: Vector3D, t: Double) -> Vector3D {
        Vector3D(
            x: x + (other.x - x) * t,
            y: y + (other.y - y) * t,
            z: z + (other.z - z) * t
        )
    }

    /// 【业务意图】：计算两个三维向量的无向夹角（弧度，范围 `[0, π]`）。
    /// 【边界条件】：使用 `atan2(|a × b|, a · b)`，比 `acos` 在极小角度下更稳定。
    /// 【副作用说明】：无。
    public func angleRadians(to other: Vector3D) -> Double {
        guard magnitudeSquared > 1e-30 && other.magnitudeSquared > 1e-30 else { return 0.0 }
        return atan2(cross(other).magnitude, dot(other))
    }

    /// 【业务意图】：将向量正交投影到参考向量方向上。
    /// 【边界条件】：参考向量接近零时返回 `.zero`。
    /// 【副作用说明】：无。
    public func projected(onto axis: Vector3D) -> Vector3D {
        let denom = axis.magnitudeSquared
        guard denom > 1e-30 else { return .zero }
        return axis * (dot(axis) / denom)
    }

    /// 【业务意图】：计算光线或动量矢量跨越单位法线面的镜面反射向量。
    /// 【边界条件】：内部自动归一化法线；法线退化时返回原向量。
    /// 【副作用说明】：无。
    public func reflected(acrossNormal normal: Vector3D) -> Vector3D {
        let n = normal.normalized
        guard n.magnitudeSquared > 0.5 else { return self }
        return self - n * (2.0 * dot(n))
    }

    /// 【业务意图】：基于三维矢量 Snell 定律计算透射折射方向单位向量。
    /// 【边界条件】：当 `k = 1 - eta^2 (1 - (n·i)^2) < 0` 时发生全内反射，返回 `nil`。
    /// 【副作用说明】：无。
    public func refracted(unitNormal: Vector3D, etaRatio: Double) -> Vector3D? {
        let incident = normalized
        var n = unitNormal.normalized
        var cosThetaI = -incident.dot(n)
        if cosThetaI < 0.0 {
            n = -n
            cosThetaI = -cosThetaI
        }
        let sin2ThetaT = etaRatio * etaRatio * max(0.0, 1.0 - cosThetaI * cosThetaI)
        if sin2ThetaT > 1.0 {
            return nil
        }
        let cosThetaT = sqrt(max(0.0, 1.0 - sin2ThetaT))
        return (incident * etaRatio + n * (etaRatio * cosThetaI - cosThetaT)).normalized
    }

    /// 【业务意图】：利用 Rodrigues 旋转公式将当前向量绕任意三维轴逆时针旋转给定弧度角。
    /// 【边界条件】：若旋转轴为零向量则原样返回。
    /// 【副作用说明】：无。
    public func rotated(aroundAxis axis: Vector3D, byRadians radians: Double) -> Vector3D {
        let k = axis.normalized
        guard k.magnitudeSquared > 0.5 else { return self }
        let c = cos(radians)
        let s = sin(radians)
        return self * c + k.cross(self) * s + k * (k.dot(self) * (1.0 - c))
    }

    /// 【业务意图】：转换直角坐标为球坐标 `(radius, azimuthRad, elevationRad)`。
    /// 【边界条件】：原点返回全零；仰角在 `[-π/2, π/2]` 范围。
    /// 【副作用说明】：无。
    public func sphericalCoordinates() -> (radius: Double, azimuthRad: Double, elevationRad: Double) {
        let r = magnitude
        guard r > 1e-15 else { return (0.0, 0.0, 0.0) }
        let azimuth = AngleHelper.wrapZeroToTwoPi(atan2(y, x))
        let elevation = asin(min(1.0, max(-1.0, z / r)))
        return (r, azimuth, elevation)
    }

    /// 【业务意图】：从球坐标还原三维笛卡尔向量。
    /// 【边界条件】：半径允许任意值（负值等效反向）。
    /// 【副作用说明】：无。
    public static func fromSpherical(
        radius: Double,
        azimuthRad: Double,
        elevationRad: Double
    ) -> Vector3D {
        let cosEl = cos(elevationRad)
        return Vector3D(
            x: radius * cosEl * cos(azimuthRad),
            y: radius * cosEl * sin(azimuthRad),
            z: radius * sin(elevationRad)
        )
    }

    /// 三维向量加法。
    public static func + (lhs: Vector3D, rhs: Vector3D) -> Vector3D {
        Vector3D(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
    }

    /// 三维向量减法。
    public static func - (lhs: Vector3D, rhs: Vector3D) -> Vector3D {
        Vector3D(x: lhs.x - rhs.x, y: lhs.y - rhs.y, z: lhs.z - rhs.z)
    }

    /// 三维向量取反。
    public static prefix func - (value: Vector3D) -> Vector3D {
        Vector3D(x: -value.x, y: -value.y, z: -value.z)
    }

    /// 三维向量右乘标量。
    public static func * (lhs: Vector3D, rhs: Double) -> Vector3D {
        Vector3D(x: lhs.x * rhs, y: lhs.y * rhs, z: lhs.z * rhs)
    }

    /// 标量左乘三维向量。
    public static func * (lhs: Double, rhs: Vector3D) -> Vector3D {
        Vector3D(x: lhs * rhs.x, y: lhs * rhs.y, z: lhs * rhs.z)
    }

    /// 三维向量标量除法（防零除保护）。
    public static func / (lhs: Vector3D, rhs: Double) -> Vector3D {
        guard abs(rhs) > 1e-18 else { return .zero }
        return Vector3D(x: lhs.x / rhs, y: lhs.y / rhs, z: lhs.z / rhs)
    }
}

/// 【职责说明】：提供行主序 3×3 实数矩阵及天体坐标旋转、周焦点（Perifocal）至惯性系正交变换。
/// 【设计模式】：不可变线性代数矩阵值对象。
/// 【设计原则】：遵循单一职责原则(SRP)与数值线性代数稳定性要求。
public struct Matrix3x3: Sendable, Codable, Equatable, Hashable {
    /// 第一行元素 `(m00, m01, m02)`。
    public var m00: Double, m01: Double, m02: Double
    /// 第二行元素 `(m10, m11, m12)`。
    public var m10: Double, m11: Double, m12: Double
    /// 第三行元素 `(m20, m21, m22)`。
    public var m20: Double, m21: Double, m22: Double

    /// 3×3 单位矩阵。
    public static let identity = Matrix3x3(
        m00: 1, m01: 0, m02: 0,
        m10: 0, m11: 1, m12: 0,
        m20: 0, m21: 0, m22: 1
    )

    /// 3×3 零矩阵。
    public static let zero = Matrix3x3(
        m00: 0, m01: 0, m02: 0,
        m10: 0, m11: 0, m12: 0,
        m20: 0, m21: 0, m22: 0
    )

    /// 【业务意图】：按行主序九个元素显式构造 3×3 矩阵。
    /// 【边界条件】：无特殊限制。
    /// 【副作用说明】：无。
    public init(
        m00: Double, m01: Double, m02: Double,
        m10: Double, m11: Double, m12: Double,
        m20: Double, m21: Double, m22: Double
    ) {
        self.m00 = m00; self.m01 = m01; self.m02 = m02
        self.m10 = m10; self.m11 = m11; self.m12 = m12
        self.m20 = m20; self.m21 = m21; self.m22 = m22
    }

    /// 矩阵迹（主对角线之和）。
    public var trace: Double {
        m00 + m11 + m22
    }

    /// 矩阵行列式。
    public var determinant: Double {
        m00 * (m11 * m22 - m12 * m21)
            - m01 * (m10 * m22 - m12 * m20)
            + m02 * (m10 * m21 - m11 * m20)
    }

    /// 返回转置矩阵。
    public var transposed: Matrix3x3 {
        Matrix3x3(
            m00: m00, m01: m10, m02: m20,
            m10: m01, m11: m11, m12: m21,
            m20: m02, m21: m12, m22: m22
        )
    }

    /// 【业务意图】：基于伴随矩阵法计算精确逆矩阵。
    /// 【边界条件】：行列式绝对值小于 `1e-16` 判定为奇异矩阵，返回 `nil`。
    /// 【副作用说明】：无。
    public func inverted() -> Matrix3x3? {
        let det = determinant
        guard abs(det) > 1e-16 else { return nil }
        let invDet = 1.0 / det
        return Matrix3x3(
            m00: (m11 * m22 - m12 * m21) * invDet,
            m01: (m02 * m21 - m01 * m22) * invDet,
            m02: (m01 * m12 - m02 * m11) * invDet,
            m10: (m12 * m20 - m10 * m22) * invDet,
            m11: (m00 * m22 - m02 * m20) * invDet,
            m12: (m02 * m10 - m00 * m12) * invDet,
            m20: (m10 * m21 - m11 * m20) * invDet,
            m21: (m01 * m20 - m00 * m21) * invDet,
            m22: (m00 * m11 - m01 * m10) * invDet
        )
    }

    /// 矩阵左乘三维列向量 $\mathbf{M}\mathbf{v}$。
    public static func * (lhs: Matrix3x3, rhs: Vector3D) -> Vector3D {
        Vector3D(
            x: lhs.m00 * rhs.x + lhs.m01 * rhs.y + lhs.m02 * rhs.z,
            y: lhs.m10 * rhs.x + lhs.m11 * rhs.y + lhs.m12 * rhs.z,
            z: lhs.m20 * rhs.x + lhs.m21 * rhs.y + lhs.m22 * rhs.z
        )
    }

    /// 两个 3×3 矩阵相乘。
    public static func * (lhs: Matrix3x3, rhs: Matrix3x3) -> Matrix3x3 {
        Matrix3x3(
            m00: lhs.m00 * rhs.m00 + lhs.m01 * rhs.m10 + lhs.m02 * rhs.m20,
            m01: lhs.m00 * rhs.m01 + lhs.m01 * rhs.m11 + lhs.m02 * rhs.m21,
            m02: lhs.m00 * rhs.m02 + lhs.m01 * rhs.m12 + lhs.m02 * rhs.m22,
            m10: lhs.m10 * rhs.m00 + lhs.m11 * rhs.m10 + lhs.m12 * rhs.m20,
            m11: lhs.m10 * rhs.m01 + lhs.m11 * rhs.m11 + lhs.m12 * rhs.m21,
            m12: lhs.m10 * rhs.m02 + lhs.m11 * rhs.m12 + lhs.m12 * rhs.m22,
            m20: lhs.m20 * rhs.m00 + lhs.m21 * rhs.m10 + lhs.m22 * rhs.m20,
            m21: lhs.m20 * rhs.m01 + lhs.m21 * rhs.m11 + lhs.m22 * rhs.m21,
            m22: lhs.m20 * rhs.m02 + lhs.m21 * rhs.m12 + lhs.m22 * rhs.m22
        )
    }

    /// 构造绕 X 轴右手旋转矩阵。
    public static func rotationX(_ radians: Double) -> Matrix3x3 {
        let c = cos(radians)
        let s = sin(radians)
        return Matrix3x3(
            m00: 1, m01: 0, m02: 0,
            m10: 0, m11: c, m12: -s,
            m20: 0, m21: s, m22: c
        )
    }

    /// 构造绕 Y 轴右手旋转矩阵。
    public static func rotationY(_ radians: Double) -> Matrix3x3 {
        let c = cos(radians)
        let s = sin(radians)
        return Matrix3x3(
            m00: c, m01: 0, m02: s,
            m10: 0, m11: 1, m12: 0,
            m20: -s, m21: 0, m22: c
        )
    }

    /// 构造绕 Z 轴右手旋转矩阵。
    public static func rotationZ(_ radians: Double) -> Matrix3x3 {
        let c = cos(radians)
        let s = sin(radians)
        return Matrix3x3(
            m00: c, m01: -s, m02: 0,
            m10: s, m11: c, m12: 0,
            m20: 0, m21: 0, m22: 1
        )
    }

    /// 【业务意图】：利用 Rodrigues 公式构造绕任意单位轴旋转给定弧度的 3×3 正交矩阵。
    /// 【边界条件】：旋转轴模长过小时返回单位矩阵。
    /// 【副作用说明】：无。
    public static func rotation(axis: Vector3D, radians: Double) -> Matrix3x3 {
        let u = axis.normalized
        guard u.magnitudeSquared > 0.5 else { return .identity }
        let c = cos(radians)
        let s = sin(radians)
        let t = 1.0 - c
        return Matrix3x3(
            m00: t * u.x * u.x + c,
            m01: t * u.x * u.y - s * u.z,
            m02: t * u.x * u.z + s * u.y,
            m10: t * u.x * u.y + s * u.z,
            m11: t * u.y * u.y + c,
            m12: t * u.y * u.z - s * u.x,
            m20: t * u.x * u.z - s * u.y,
            m21: t * u.y * u.z + s * u.x,
            m22: t * u.z * u.z + c
        )
    }

    /// 【业务意图】：构造从轨道近焦点坐标系 (PQW) 到惯性赤道/黄道坐标系 (IJK) 的旋转矩阵 $\mathbf{R}_z(\Omega)\mathbf{R}_x(i)\mathbf{R}_z(\omega)$。
    /// 【边界条件】：所有角度均为弧度，保持行列式严格为 $+1$。
    /// 【副作用说明】：无。
    public static func perifocalToInertial(
        raanRad: Double,
        inclinationRad: Double,
        argPeriapsisRad: Double
    ) -> Matrix3x3 {
        rotationZ(raanRad) * rotationX(inclinationRad) * rotationZ(argPeriapsisRad)
    }
}

/// 【职责说明】：表示复数标量，服务于波前光学相干叠加、艾里斑衍射积分与四次多项式求解。
/// 【设计模式】：不可变代数数值类型。
/// 【设计原则】：遵循单一职责原则(SRP)。
public struct ComplexScalar: Sendable, Codable, Equatable, Hashable {
    /// 实部。
    public var real: Double
    /// 虚部。
    public var imaginary: Double

    /// 复数零 `0 + 0i`。
    public static let zero = ComplexScalar(real: 0.0, imaginary: 0.0)
    /// 实单位元 `1 + 0i`。
    public static let one = ComplexScalar(real: 1.0, imaginary: 0.0)
    /// 虚数单位 `0 + 1i`。
    public static let i = ComplexScalar(real: 0.0, imaginary: 1.0)

    /// 【业务意图】：初始化复数。
    /// 【边界条件】：支持任意浮点值。
    /// 【副作用说明】：无。
    public init(real: Double, imaginary: Double = 0.0) {
        self.real = real
        self.imaginary = imaginary
    }

    /// 从极坐标幅值与相位构造复数 $r e^{i\theta}$。
    public static func fromPolar(magnitude: Double, phaseRadians: Double) -> ComplexScalar {
        ComplexScalar(
            real: magnitude * cos(phaseRadians),
            imaginary: magnitude * sin(phaseRadians)
        )
    }

    /// 模平方 $|z|^2$。
    public var magnitudeSquared: Double {
        real * real + imaginary * imaginary
    }

    /// 复数模 $|z|$。
    public var magnitude: Double {
        hypot(real, imaginary)
    }

    /// 主辐角相位（弧度）。
    public var phaseRadians: Double {
        atan2(imaginary, real)
    }

    /// 共轭复数 $\bar{z}$。
    public var conjugate: ComplexScalar {
        ComplexScalar(real: real, imaginary: -imaginary)
    }

    /// 【业务意图】：计算复指数 $e^{a + bi} = e^a(\cos b + i\sin b)$。
    /// 【边界条件】：实部极大时可能产生标准浮点溢出。
    /// 【副作用说明】：无。
    public func exp() -> ComplexScalar {
        let factor = Foundation.exp(real)
        return ComplexScalar(real: factor * cos(imaginary), imaginary: factor * sin(imaginary))
    }

    /// 【业务意图】：计算主平方根。
    /// 【边界条件】：对负实轴返回正虚部根。
    /// 【副作用说明】：无。
    public func sqrt() -> ComplexScalar {
        let r = magnitude
        guard r > 0 else { return .zero }
        if real >= 0 {
            let re = Foundation.sqrt((r + real) * 0.5)
            let im = imaginary / (2.0 * re)
            return ComplexScalar(real: re, imaginary: im)
        } else {
            let im = (imaginary >= 0 ? 1.0 : -1.0) * Foundation.sqrt((r - real) * 0.5)
            let re = imaginary / (2.0 * im)
            return ComplexScalar(real: re, imaginary: im)
        }
    }

    /// 复数加法。
    public static func + (lhs: ComplexScalar, rhs: ComplexScalar) -> ComplexScalar {
        ComplexScalar(real: lhs.real + rhs.real, imaginary: lhs.imaginary + rhs.imaginary)
    }

    /// 复数减法。
    public static func - (lhs: ComplexScalar, rhs: ComplexScalar) -> ComplexScalar {
        ComplexScalar(real: lhs.real - rhs.real, imaginary: lhs.imaginary - rhs.imaginary)
    }

    /// 复数乘法。
    public static func * (lhs: ComplexScalar, rhs: ComplexScalar) -> ComplexScalar {
        ComplexScalar(
            real: lhs.real * rhs.real - lhs.imaginary * rhs.imaginary,
            imaginary: lhs.real * rhs.imaginary + lhs.imaginary * rhs.real
        )
    }

    /// 复数除法（采用 Smith 缩放算法防止大分量平方溢出）。
    public static func / (lhs: ComplexScalar, rhs: ComplexScalar) -> ComplexScalar {
        if abs(rhs.real) >= abs(rhs.imaginary) {
            guard abs(rhs.real) > 1e-18 else { return .zero }
            let ratio = rhs.imaginary / rhs.real
            let denom = rhs.real + rhs.imaginary * ratio
            return ComplexScalar(
                real: (lhs.real + lhs.imaginary * ratio) / denom,
                imaginary: (lhs.imaginary - lhs.real * ratio) / denom
            )
        } else {
            guard abs(rhs.imaginary) > 1e-18 else { return .zero }
            let ratio = rhs.real / rhs.imaginary
            let denom = rhs.imaginary + rhs.real * ratio
            return ComplexScalar(
                real: (lhs.real * ratio + lhs.imaginary) / denom,
                imaginary: (lhs.imaginary * ratio - lhs.real) / denom
            )
        }
    }
}

/// 【职责说明】：提供天文、轨道与光学角度单位换算及周期卷绕辅助工具。
/// 【设计模式】：静态工具命名空间（Stateless Utility Namespace）。
/// 【设计原则】：遵循单一职责原则(SRP)。
public enum AngleHelper {
    /// 角度转弧度常数 $\pi / 180$。
    public static let degToRad = Double.pi / 180.0
    /// 弧度转角度常数 $180 / \pi$。
    public static let radToDeg = 180.0 / Double.pi
    /// $2\pi$ 常数。
    public static let twoPi = 2.0 * Double.pi
    /// 角秒转弧度常数。
    public static let arcsecToRad = Double.pi / (180.0 * 3600.0)

    /// 角度转换为弧度。
    public static func degreesToRadians(_ degrees: Double) -> Double {
        degrees * degToRad
    }

    /// 弧度转换为角度。
    public static func radiansToDegrees(_ radians: Double) -> Double {
        radians * radToDeg
    }

    /// 赤经小时数（0~24h）转换为弧度。
    public static func hoursToRadians(_ hours: Double) -> Double {
        hours * 15.0 * degToRad
    }

    /// 弧度转换为赤经小时数 `[0, 24)`。
    public static func radiansToHours(_ radians: Double) -> Double {
        wrapZeroTo360(radiansToDegrees(radians)) / 15.0
    }

    /// 角秒转换为弧度。
    public static func arcsecondsToRadians(_ arcseconds: Double) -> Double {
        arcseconds * arcsecToRad
    }

    /// 弧度转换为角秒。
    public static func radiansToArcseconds(_ radians: Double) -> Double {
        radians / arcsecToRad
    }

    /// 将弧度规范化到半开区间 `[0, 2π)`。
    public static func wrapZeroToTwoPi(_ radians: Double) -> Double {
        let mod = radians.truncatingRemainder(dividingBy: twoPi)
        return mod >= 0.0 ? mod : mod + twoPi
    }

    /// 将弧度规范化到对称区间 `[-π, π)`。
    public static func wrapMinusPiToPi(_ radians: Double) -> Double {
        let wrapped = wrapZeroToTwoPi(radians + Double.pi) - Double.pi
        return wrapped
    }

    /// 将角度规范化到半开区间 `[0, 360)`。
    public static func wrapZeroTo360(_ degrees: Double) -> Double {
        let mod = degrees.truncatingRemainder(dividingBy: 360.0)
        return mod >= 0.0 ? mod : mod + 360.0
    }

    /// 将角度规范化到对称区间 `[-180, 180)`。
    public static func wrapMinus180To180(_ degrees: Double) -> Double {
        wrapZeroTo360(degrees + 180.0) - 180.0
    }

    /// 计算从 `from` 到 `to` 的最短有符号角差（弧度，位于 `[-π, π)`）。
    public static func shortestSignedDifferenceRadians(from: Double, to: Double) -> Double {
        wrapMinusPiToPi(to - from)
    }

    /// 将十进制度数格式化为英文天文度分秒遥测文本（如 `+40° 26′ 46″`）。
    public static func formatDMS(_ degrees: Double, includePlusSign: Bool = false) -> String {
        let sign = degrees < 0 ? "-" : (includePlusSign ? "+" : "")
        let absDeg = abs(degrees)
        let d = Int(absDeg)
        let remMin = (absDeg - Double(d)) * 60.0
        let m = Int(remMin)
        let s = Int(((remMin - Double(m)) * 60.0).rounded()) % 60
        return String(format: "%@%02d° %02d′ %02d″", sign, d, m, s)
    }

    /// 将赤经小时数格式化为英文时分秒文本（如 `05h 55m 10s`）。
    public static func formatHMS(_ hours: Double) -> String {
        let wrapped = wrapZeroTo360(hours * 15.0) / 15.0
        let h = Int(wrapped)
        let remMin = (wrapped - Double(h)) * 60.0
        let m = Int(remMin)
        let s = Int(((remMin - Double(m)) * 60.0).rounded()) % 60
        return String(format: "%02dh %02dm %02ds", h, m, s)
    }
}

/// 【职责说明】：提供线性、二次、三次与四次多项式实根精确解析求解与牛顿迭代工具，用于光学非球面求交与开普勒/兰伯特方程数值求根。
/// 【设计模式】：无状态数值算法库（Pure Numerical Solver）。
/// 【设计原则】：遵循单一职责原则(SRP)与病态方程数值稳定性原则。
public enum PolynomialSolver {
    /// 【业务意图】：采用 Horner 法高效计算多项式 $\sum c_k x^k$ 在 `x` 处的值（系数按升幂排列 `c0 + c1*x + ...`）。
    /// 【边界条件】：空系数数组返回 `0.0`。
    /// 【副作用说明】：无。
    public static func evaluateHorner(ascendingCoefficients: [Double], at x: Double) -> Double {
        var accumulator = 0.0
        for coeff in ascendingCoefficients.reversed() {
            accumulator = accumulator * x + coeff
        }
        return accumulator
    }

    /// 【业务意图】：求解一次方程 $ax + b = 0$。
    /// 【边界条件】：`a` 接近零返回空数组。
    /// 【副作用说明】：无。
    public static func solveLinear(a: Double, b: Double) -> [Double] {
        guard abs(a) > 1e-14 else { return [] }
        return [-b / a]
    }

    /// 【业务意图】：采用稳定 Citardauq 公式求解二次方程 $ax^2 + bx + c = 0$ 的全部升序实根，避免大数抵消。
    /// 【边界条件】：退化为一次方程时自动降阶；判别式负值时处理极小浮点负容差 `-1e-13`。
    /// 【副作用说明】：无。
    public static func solveQuadraticReal(a: Double, b: Double, c: Double) -> [Double] {
        guard abs(a) > 1e-14 else {
            return solveLinear(a: b, b: c)
        }
        let discriminant = b * b - 4.0 * a * c
        if discriminant < -1e-12 * max(1.0, b * b + abs(4.0 * a * c)) {
            return []
        }
        let clampedDisc = max(0.0, discriminant)
        let sqrtD = sqrt(clampedDisc)
        let q = -0.5 * (b + (b >= 0.0 ? sqrtD : -sqrtD))
        if abs(q) < 1e-15 {
            let root = -b / (2.0 * a)
            return [root]
        }
        let r1 = q / a
        let r2 = c / q
        return r1 <= r2 ? [r1, r2] : [r2, r1]
    }

    /// 【业务意图】：求解实系数三次方程 $ax^3 + bx^2 + cx + d = 0$ 的全部实根（升序排列）。
    /// 【边界条件】：首项退化自动转二次；采用三角函数法处理三个相异实根与 Cardano 公式处理单实根。
    /// 【副作用说明】：无。
    public static func solveCubicReal(a: Double, b: Double, c: Double, d: Double) -> [Double] {
        guard abs(a) > 1e-14 else {
            return solveQuadraticReal(a: b, b: c, c: d)
        }
        let invA = 1.0 / a
        let a2 = b * invA
        let a1 = c * invA
        let a0 = d * invA

        let q = (3.0 * a1 - a2 * a2) / 9.0
        let r = (9.0 * a2 * a1 - 27.0 * a0 - 2.0 * a2 * a2 * a2) / 54.0
        let discriminant = q * q * q + r * r
        let shift = -a2 / 3.0

        var roots: [Double]
        if discriminant > 1e-14 {
            let sqrtD = sqrt(discriminant)
            let s = cbrt(r + sqrtD)
            let t = cbrt(r - sqrtD)
            roots = [shift + s + t]
        } else if abs(discriminant) <= 1e-14 {
            let s = cbrt(r)
            let r1 = shift + 2.0 * s
            let r2 = shift - s
            roots = abs(r1 - r2) < 1e-11 ? [r1] : [r1, r2]
        } else {
            let rho = sqrt(max(0.0, -q * q * q))
            let cosArg = min(1.0, max(-1.0, r / max(1e-30, rho)))
            let theta = acos(cosArg)
            let twoSqrtMinusQ = 2.0 * sqrt(max(0.0, -q))
            roots = [
                shift + twoSqrtMinusQ * cos(theta / 3.0),
                shift + twoSqrtMinusQ * cos((theta + 2.0 * Double.pi) / 3.0),
                shift + twoSqrtMinusQ * cos((theta + 4.0 * Double.pi) / 3.0)
            ]
        }
        return roots.sorted()
    }

    /// 【业务意图】：利用 Ferrari 降阶三次预解式求解实系数四次方程 $ax^4 + bx^3 + cx^2 + dx + e = 0$ 的全部实根。
    /// 【边界条件】：首项退化自动降阶为三次方程；适用于高精度非球面光学求交与圆锥曲线最近点求解。
    /// 【副作用说明】：无。
    public static func solveQuarticReal(a: Double, b: Double, c: Double, d: Double, e: Double) -> [Double] {
        guard abs(a) > 1e-14 else {
            return solveCubicReal(a: b, b: c, c: d, d: e)
        }
        let invA = 1.0 / a
        let b1 = b * invA
        let c1 = c * invA
        let d1 = d * invA
        let e1 = e * invA

        let b1Sq = b1 * b1
        let p = c1 - 0.375 * b1Sq
        let q = d1 - 0.5 * b1 * c1 + 0.125 * b1Sq * b1
        let r = e1 - 0.25 * b1 * d1 + 0.0625 * b1Sq * c1 - 0.01171875 * b1Sq * b1Sq
        let shift = -0.25 * b1

        var roots: [Double] = []
        if abs(q) < 1e-13 {
            let ySquaredRoots = solveQuadraticReal(a: 1.0, b: p, c: r)
            for y2 in ySquaredRoots where y2 >= -1e-12 {
                let y = sqrt(max(0.0, y2))
                roots.append(shift + y)
                if y > 1e-12 {
                    roots.append(shift - y)
                }
            }
            return roots.sorted()
        }

        let resolventRoots = solveCubicReal(
            a: 1.0,
            b: 2.0 * p,
            c: p * p - 4.0 * r,
            d: -q * q
        )
        guard let z = resolventRoots.last(where: { $0 >= -1e-12 }) ?? resolventRoots.last else {
            return []
        }
        let m = sqrt(max(0.0, z))
        if m < 1e-13 {
            return []
        }
        let halfSum = 0.5 * (p + z)
        let qOverTwoM = q / (2.0 * m)
        roots.append(contentsOf: solveQuadraticReal(a: 1.0, b: m, c: halfSum - qOverTwoM).map { $0 + shift })
        roots.append(contentsOf: solveQuadraticReal(a: 1.0, b: -m, c: halfSum + qOverTwoM).map { $0 + shift })
        return roots.sorted()
    }

    /// 【业务意图】：安全带区间钳制保护的 Newton-Raphson 一维求根器，用于求解开普勒方程与非球面光线交点。
    /// 【边界条件】：导数过小或超出迭代上限时返回当前最接近收敛解或 `nil`。
    /// 【副作用说明】：无。
    public static func newtonRaphson(
        initialGuess: Double,
        tolerance: Double = 1e-12,
        maxIterations: Int = 48,
        bounds: ClosedRange<Double>? = nil,
        evaluate: (Double) -> (value: Double, derivative: Double)
    ) -> Double? {
        var x = initialGuess
        if let bounds {
            x = min(bounds.upperBound, max(bounds.lowerBound, x))
        }
        for _ in 0..<maxIterations {
            let (fx, dfx) = evaluate(x)
            if abs(fx) <= tolerance {
                return x
            }
            guard abs(dfx) > 1e-15 else {
                return nil
            }
            var next = x - fx / dfx
            if let bounds {
                next = min(bounds.upperBound, max(bounds.lowerBound, next))
            }
            if abs(next - x) <= tolerance {
                return next
            }
            x = next
        }
        let finalResidual = abs(evaluate(x).value)
        return finalResidual <= max(1e-7, tolerance * 100.0) ? x : nil
    }
}
