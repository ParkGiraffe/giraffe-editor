---
description: Swift 소스와 테스트 스타일 규칙
paths:
  - "Sources/**"
  - "Tests/**"
---

- 파일당 타입 하나, 파일명 = 타입명.
- 2-스페이스 인덴트.
- 모델은 값 타입(struct/enum), Equatable과 Sendable 준수.
- static 팩토리와 헬퍼는 extension 블록으로 분리한다.
- 편집 동작은 EditorState의 순수 함수로만 추가한다. 뷰에 키 동작 로직을 넣지 않는다.
- 테스트 제목은 한국어 도메인 언어로 쓴다. 예: "섹션 제목 시작에서 백스페이스는 제목을 문단으로 되돌린다".
