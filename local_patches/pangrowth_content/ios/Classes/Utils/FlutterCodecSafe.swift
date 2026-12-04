import Foundation
import Flutter

/// 把任意对象转换成 Flutter 标准消息编解码器（StandardMessageCodec）能接受的值。
///
/// 背景：StandardMessageCodec 只支持 NSNull / NSNumber / NSString / NSData /
/// NSArray / NSDictionary / FlutterStandardTypedData。第三方 SDK（短剧、广告等）
/// 在 userInfo / 回调参数里经常会塞 NSError、Swift Error、自定义模型对象，
/// 一旦这些值被 `result()` 或 `eventSink()` 编码，就会命中
/// `NSAssert("Unsupported value for standard codec")`，抛出 ObjC 异常后进程直接
/// abort。release 包中没有 Dart 侧 try/catch 可以拦截，表现为“启动即闪退”
/// （真实案例：iPad 上短剧 SDK start 失败，userInfo 里带 NSError，启动阶段崩溃）。
///
/// 因此所有跨平台回传的字典/数组都应先经过这里清洗。
func flutterCodecSafe(_ value: Any?) -> Any {
    guard let value = value else { return NSNull() }
    if value is NSNull { return NSNull() }
    if let v = value as? String { return v }
    if let v = value as? NSString { return v as String }

    // NSNumber 覆盖 Swift 的 Int/Double/Bool（会桥接），Bool 需要单独还原成 true/false
    if let v = value as? NSNumber {
        if CFGetTypeID(v) == CFBooleanGetTypeID() {
            return v.boolValue
        }
        return v
    }

    if let v = value as? Data { return FlutterStandardTypedData(bytes: v) }
    if let v = value as? [Any] { return v.map { flutterCodecSafe($0) } }

    if let v = value as? [String: Any] {
        var out: [String: Any] = [:]
        for (key, item) in v { out[key] = flutterCodecSafe(item) }
        return out
    }

    if let v = value as? [AnyHashable: Any] {
        var out: [String: Any] = [:]
        for (key, item) in v { out["\(key)"] = flutterCodecSafe(item) }
        return out
    }

    // NSError / Swift Error 没有对应的标准类型，降级成普通字典
    if let v = value as? NSError {
        return ["domain": v.domain, "code": v.code, "message": v.localizedDescription]
    }
    if let v = value as? Error {
        let ns = v as NSError
        return ["domain": ns.domain, "code": ns.code, "message": ns.localizedDescription]
    }

    // 兜底：其他自定义对象统一转成描述字符串，绝不让编码器崩掉
    return String(describing: value)
}

/// 递归清洗字典，保证可以直接 `result()` / `eventSink()` 回传给 Flutter。
func flutterCodecSafeDictionary(_ dict: [String: Any]?) -> [String: Any] {
    guard let dict = dict else { return [:] }
    var out: [String: Any] = [:]
    for (key, value) in dict {
        out[key] = flutterCodecSafe(value)
    }
    return out
}
