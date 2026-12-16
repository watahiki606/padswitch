import os

/// アプリ・CLI 共通のロガー。Console.app や `log show` でサブシステム名 `com.watahiki.padswitch` を
/// フィルタすると、切り替え処理で何が起きたかを追跡できる。
/// info レベルはディスクに残らず後から調べられないため、切り替えの記録は notice 以上で書く。
public enum Log {
    public static let `switch` = Logger(subsystem: "com.watahiki.padswitch", category: "switch")
}
