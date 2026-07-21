enum SampleDrafts {
  static let bugDiary = #"""
---
title: [버그일기] expo-video와 expo-audio의 안드로이드 미재생 문제
category: 미정
date: 2026-07-07
---

# [버그일기] expo-video와 expo-audio의 안드로이드 미재생 문제

**버그 발생일 : 2025년 10월 21일**

---

## 발생 경로

expo-video로 영상을 재생하려고 하니, 아이폰에서는 잘 작동했으나, 안드로이드에서는 영상 미디어 자체를 제대로 인식하지 못했습니다.

[[CODE-1]]

![](images/01.png)

## 발생 원인

안드로이드 Media3 라이브러리 버전 충돌했습니다.\
expo-video는 Media3 1.4.0을 기준으로 빌드되는데,\
expo-audio가 Media3 1.8.0을 함께 끌어오면서 런타임에 다른 인터페이스가 섞여\
onTracksSelected not implemented 예외가 난 것입니다.

**Media3 공식문서 링크 : https://developer.android.com/media/media3?hl=ko**

#ReactNative #expo #Media3

"""#
}
