import http from '@ohos.net.http';

@Entry
@Component
struct Index {
  @State message: string = '等待测试...'

  testConnection() {
    let httpRequest = http.createHttp();
    httpRequest.request(
      "http://10.138.25.88:8080/test/hello",
      {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.STRING
      },
      (err, data) => {
        if (!err) {
          this.message = "后端回复: " + data.result;
        } else {
          this.message = "请求失败: " + JSON.stringify(err);
        }
        httpRequest.destroy();
      }
    );
  }

  build() {
    Column() {
      Text(this.message).fontSize(20).margin(20)
      Button("Ping 后端 🚀")
        .onClick(() => {
          this.testConnection()
        })
    }
    .width('100%')
    .height('100%')
  }
}