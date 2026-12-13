// Use the same activity and SD mock as the private CrossPoint patch.
// Delegate each HTTP request to the Flutter test process over stdio.
#define HTTPClient MockClient
#include "mock.h"
#undef HTTPClient

struct HTTPClient : MockClient {
  int transfer(const std::string& request) {
    std::cout << request << std::endl;
    std::string line;
    if (!std::getline(std::cin, line)) std::exit(2);
    reply = line.substr(4).c_str();
    return std::stoi(line.substr(0, 3));
  }

  int GET() { return transfer("GET"); }
  int POST(const String& body) { return transfer(body); }
};

#define private public
#include "PiccoSheetActivity.h"
#undef private
#include "PiccoSheetActivity.cpp"

int main() {
  Storage.files["/picco.txt"] = R"({"ip":"10.0.0.1","key":"1234567890abcdef1234567890abcdef"})";
  GfxRenderer renderer;
  MappedInputManager input;
  PiccoSheetActivity reader(renderer, input);
  reader.onEnter();
  reader.activateIndex(0);
  assert(reader.listCount() == 24);

  // The phone stores the HP change, but the reply is lost.
  reader.activateIndex(2);
  reader.activateIndex(0);
  assert(reader.state["flight"].size());
  reader.activateIndex(5);

  PiccoSheetActivity reboot(renderer, input);
  reboot.onEnter();
  reboot.activateIndex(0);
  assert(reboot.state["flight"].isNull());
  assert(reboot.state["edits"]["HPTemp"]["value"] == 1);

  // Resolve the concurrent temporary HP change in favor of the phone.
  reboot.activateIndex(0);
  assert(reboot.state["conflict"].size() == 1);
  reboot.activateIndex(4);
  reboot.activateIndex(4);
  reboot.activateIndex(0);
  assert(reboot.state["sheet"]["resources"]["HPTemp"]["value"] == 7);
  assert(reboot.state["sheet"]["resources"]["HPCurrent"]["value"] == 27);
  assert(!reboot.state["edits"].size());
}
