// ✨ 复用 DateTimePicker 组件 (确保独立可用)
@Component
export
struct DateTimePicker {
  @Prop title: string = '';
  @Link date: Date;

  private formatFullTime(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${d} ${h}:${min}`;
  }

  build() {
    Row() {
      Row({ space: 4 }) {
        Text('📅').fontSize(14)
        Text(this.title).fontSize(14).fontColor('#6B7280')
      }
      Blank()
      Row() {
        Text(this.formatFullTime(this.date))
          .fontSize(14).fontColor('#374151').fontWeight(FontWeight.Medium)
        Text('›').fontSize(18).fontColor('#9CA3AF').margin({ left: 4, bottom: 2 })
      }
      .backgroundColor('#F3F4F6')
      .padding({ left: 10, right: 8, top: 4, bottom: 4 })
      .borderRadius(8)
    }
    .width('100%')
    .height(40)
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      DatePickerDialog.show({
        selected: this.date,
        onAccept: (value: DatePickerResult) => {
          const temp = new Date(this.date);
          temp.setFullYear(value.year!, value.month!, value.day!);
          TimePickerDialog.show({
            selected: temp,
            useMilitaryTime: true,
            onAccept: (timeRes: TimePickerResult) => {
              const final = new Date(temp);
              final.setHours(timeRes.hour!, timeRes.minute!);
              this.date = final; // Update Link
            }
          })
        }
      })
    })
  }
}