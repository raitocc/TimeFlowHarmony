// 心情列表 (Key + Emoji)
interface MoodWeatherItem {
  key: string;
  emoji: string;
  label: string;
}

export const MOOD_LIST: Array<MoodWeatherItem> = [
  { key: 'happy', emoji: '😊', label: '开心' },
  { key: 'sad', emoji: '😔', label: '低落' },
  { key: 'calm', emoji: '🌿', label: '平静' },
  { key: 'angry', emoji: '😠', label: '生气' },
  { key: 'excited', emoji: '😆', label: '兴奋' }
];

// 天气列表
export const WEATHER_LIST: Array<MoodWeatherItem> = [
  { key: 'sunny', emoji: '☀️', label: '晴天' },
  { key: 'rainy', emoji: '🌧️', label: '雨天' },
  { key: 'cloudy', emoji: '☁️', label: '阴天' },
  { key: 'snowy', emoji: '❄️', label: '雪天' }
];

// 账单分类
export const BILL_TYPES = [
  '餐饮', '交通', '购物', '娱乐', '居住', '医疗', '工资', '兼职', '其他'
];