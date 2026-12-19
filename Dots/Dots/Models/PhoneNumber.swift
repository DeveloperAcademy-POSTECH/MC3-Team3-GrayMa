//
//  PhoneNumber.swift
//  Dots
//
//  전화번호 검사와 표시 형식. 국내 번호와 해외 번호를 모두 받는다.
//

import Foundation

enum PhoneNumber {
    /// 숫자가 9~15개면 올바른 번호로 본다.
    static let validDigitCount = 9...15

    static func digits(of input: String) -> String {
        input.filter(\.isNumber)
    }

    static func isValid(_ input: String) -> Bool {
        validDigitCount.contains(digits(of: input).count)
    }

    /// 국내 번호 형식이면 하이픈을 넣고, 아니면 입력한 그대로 돌려준다.
    static func formatted(_ input: String) -> String {
        let digits = Array(digits(of: input))
        func part(_ from: Int, _ to: Int) -> String { String(digits[from..<to]) }

        switch digits.count {
        case 11 where digits.starts(with: ["0", "1"]):
            return "\(part(0, 3))-\(part(3, 7))-\(part(7, 11))"
        case 10 where digits.starts(with: ["0", "2"]):
            return "\(part(0, 2))-\(part(2, 6))-\(part(6, 10))"
        case 10 where digits.first == "0":
            return "\(part(0, 3))-\(part(3, 6))-\(part(6, 10))"
        default:
            return input
        }
    }
}
