//
//  StrengthBubbleView.swift
//  Dots
//
//  Created by 정승균 on 2023/07/25.
//

import SwiftUI

struct StrengthBubbleView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @State var dragOffset: CGSize = .zero
    @State var startAnimation: Bool = true
    @Binding var isTapped: Bool
    
    let myStrength: [MyStrengthEntity]
    /// 1이면 기본 크기. 펼친 화면처럼 공간이 넓으면 버블, 간격, 이름을 같이 키운다.
    var scale: CGFloat = 1
    
    var body: some View {
        VStack {
            TimelineView(.animation(minimumInterval: 3.6, paused: false)) { _ in
                let offset: [Int : CGSize] = setupRandomOffset()
                
                ZStack {
                    Rectangle()
                        .fill(.linearGradient(stops: [
                            Gradient.Stop(color: Color(red: 0.87, green: 0.29, blue: 0.28), location: 0.00),
                            Gradient.Stop(color: Color(red: 0.96, green: 0.93, blue: 0.86), location: 1.00),
                        ],
                                              startPoint: UnitPoint(x: 1.06, y: 0.94),
                                              endPoint: UnitPoint(x: 0.16, y: 0.09)))
                        .mask {
                            Canvas { context, size in
                                context.addFilter(.alphaThreshold(min: 0.5, color: .theme.secondary))
                                context.addFilter(.blur(radius: 10 * scale))
                                context.drawLayer { ctx in
                                    for index in 0...myStrength.count - 1 {
                                        if let resolvedView = context.resolveSymbol(id: index) {
                                            ctx.draw(resolvedView, at: CGPoint(x: size.width / 2, y: size.height / 2))
                                        }
                                    }
                                }
                            } symbols: {
                                ForEach(0...myStrength.count - 1, id: \.self) { index in
                                    ClubbedRoundedRectangle(offset: offset[index] ?? .zero, ballLevel: StrengthLevel(level: myStrength[index].strengthLevel))
                                        .tag(index)
                                }
                            }
                        }
                    
                    Canvas { context, size in
                        context.drawLayer { ctx in
                            for index in 0...myStrength.count - 1 {
                                if let resolvedView = context.resolveSymbol(id: index) {
                                    ctx.draw(resolvedView, at: CGPoint(x: size.width / 2, y: size.height / 2))
                                }
                            }
                        }
                    } symbols: {
                        ForEach(0...myStrength.count - 1, id: \.self) { index in
                            Name(offset: offset[index] ?? .zero, name: myStrength[index].ownStrength?.strengthName)
                                .tag(index)
                        }
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                startAnimation.toggle()
            }
        }
    }
    
    /// 버블마다 정해진 자리(삼각형)를 두고 그 주변에서만 조금씩 움직여서, 이름끼리 겹치지 않게 한다.
    static let anchors: [CGSize] = [
        CGSize(width: 0, height: -50),
        CGSize(width: -68, height: 38),
        CGSize(width: 68, height: 38)
    ]
    static let drift: ClosedRange<CGFloat> = -10...10

    func setupRandomOffset() -> [Int : CGSize] {
        var offsetList: [Int : CGSize] = [:]

        for (index, anchor) in Self.anchors.enumerated() {
            offsetList[index] = CGSize(width: (anchor.width + .random(in: Self.drift)) * scale,
                                       height: (anchor.height + .random(in: Self.drift)) * scale)
        }

        return offsetList
    }
    
    @ViewBuilder
    func Name(offset: CGSize, name: String?) -> some View {
        Text(name ?? "")
            .font(scale >= 1.4 ? .headline : .subheadline)
            .foregroundStyle(Color.theme.bgPrimary)
            .offset(offset)
            .frame(maxWidth: 100 * scale)
            .lineLimit(2)
            .animation(.easeInOut(duration: 3.6), value: offset)
            .multilineTextAlignment(.center)
    }
    
    @ViewBuilder
    func ClubbedRoundedRectangle(offset: CGSize, ballLevel: StrengthLevel) -> some View {
        Circle()
            .fill(.linearGradient(stops: [
                                    Gradient.Stop(color: Color(red: 0.87, green: 0.29, blue: 0.28), location: 0.00),
                                    Gradient.Stop(color: Color(red: 0.96, green: 0.93, blue: 0.86), location: 1.00),
                                ],
                                                      startPoint: UnitPoint(x: 1.06, y: 0.94),
                                                      endPoint: UnitPoint(x: 0.16, y: 0.09)))
            .frame(width: ballLevel.ballSize * 1.25 * scale, height: ballLevel.ballSize * 1.25 * scale)
            .offset(offset)
            .animation(.easeInOut(duration: 3.6), value: offset)
            .blur(radius: 10 * scale)
            .opacity(0.9)
            .scaleEffect(isTapped ? 1.15 : 1.0)
    }
}


