//
//  TextStyles.swift
//  Dots
//
//  Created by 김다빈 on 2023/07/18.
//

import SwiftUI

// 글자 크기는 시스템 텍스트 스타일을 따라서, 사용자가 설정한 글자 크기와 언어별 줄 높이에 맞춰진다.

struct regularLargeTitle: ViewModifier {
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.largeTitle)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
    
}

struct boldLargeTitle: ViewModifier {
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.largeTitle)
            .fontWeight(.bold)
            .foregroundColor(colorName)
    }
    
}

struct regularTitle1: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.title)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct boldTitle1: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.title)
            .fontWeight(.bold)
            .foregroundColor(colorName)
    }
}

struct regularTitle2: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.title2)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct boldTitle2: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.title2)
            .fontWeight(.bold)
            .foregroundColor(colorName)
    }
}

struct regularTitle3: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.title3)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct semiBoldTitle3: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.title3)
            .fontWeight(.semibold)
            .foregroundColor(colorName)
    }
}

struct regularBody: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.body)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct semiBoldBody: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.body)
            .fontWeight(.semibold)
            .foregroundColor(colorName)
    }
}

struct regularCallout: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.callout)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct semiBoldCallout: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.callout)
            .fontWeight(.semibold)
            .foregroundColor(colorName)
    }
}

struct boldCallout: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.callout)
            .fontWeight(.bold)
            .foregroundColor(colorName)
    }
}

struct regularSubHeadLine: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.subheadline)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct semiBoldSubHeadLine: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.subheadline)
            .fontWeight(.semibold)
            .foregroundColor(colorName)
    }
}

struct regularFootNote: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.footnote)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct semiBoldFootNote: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.footnote)
            .fontWeight(.semibold)
            .foregroundColor(colorName)
    }
}

struct regularCaption1: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.caption)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct mediumCaption1: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(colorName)
    }
}

struct regularCaption2: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.caption2)
            .fontWeight(.regular)
            .foregroundColor(colorName)
    }
}

struct semiBoldCaption2: ViewModifier{
    var colorName: Color
    
    func body(content: Content) -> some View {
        content
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(colorName)
    }
}

