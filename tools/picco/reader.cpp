#define PICCO_BRIDGE
#include "mock.h"
#define private public
#include "PiccoSheetActivity.h"
#undef private
#include "PiccoSheetActivity.cpp"

int main() {
  GfxRenderer renderer;
  MappedInputManager input;
  PiccoSheetActivity reader(renderer, input);
  reader.onEnter();
  reader.activateIndex(0);
  assert(reader.listCount() == 25);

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

  reboot.activateIndex(0);
  assert(reboot.book && reboot.state["sheet"]["layout"]==2);
  assert(reboot.state["sheet"]["resources"].size()>=338);
  for(int page=0;page<20;page++){
    reboot.book->page=page;
    reboot.book->draw(renderer,reboot.state.as<JsonVariantConst>());
    assert(reboot.book->count>0 && reboot.book->count<reboot.book->maxTargets);
  }
  auto write=[&](const char* k,const char* v){
    strcpy(reboot.book->key,k);
    strcpy(reboot.book->draft,v);
    assert(reboot.bookChange(false,false));
  };
  write("Backstory","Città di Elèna");
  write("Check Box 23","2");
  write("PiccoRange1","special");
  write("PiccoAmmo1","0");
  write("CharacterName","Mirè");
  reboot.activateIndex(0);
  assert(reboot.state["flight"].size());
  write("Backstory","Dopo la città");
  PiccoSheetActivity again(renderer,input);
  again.onEnter();
  again.activateIndex(0);
  assert(!again.state["flight"].size());
  assert(again.state["edits"]["Backstory"]["value"]=="Dopo la città");
  again.activateIndex(0);
  assert(!again.state["edits"].size());
  assert(again.state["sheet"]["resources"]["Backstory"]["value"]=="Dopo la città");

  PiccoSheetActivity finalReader(renderer,input);
  finalReader.onEnter();
  assert(finalReader.state["sheet"]["name"]=="Mirè");
  assert(finalReader.state["sheet"]["resources"]["CharacterName 2"]["value"]=="Mirè");
  strcpy(finalReader.book->key,"HPCurrent");
  strcpy(finalReader.book->draft,"35");
  assert(finalReader.bookChange(false,false));
  finalReader.activateIndex(0);
  assert(finalReader.state["flight"].isNull());
  assert(finalReader.state["sheet"]["resources"]["HPMax"]["value"]=="31");
  assert(finalReader.state["edits"]["HPCurrent"]["value"]=="35");
  strcpy(finalReader.book->draft,"30");
  assert(finalReader.bookChange(false,false));
  finalReader.activateIndex(0);
  assert(!finalReader.state["edits"].size());
  finalReader.activateIndex(0);
  assert(finalReader.lastSuccess);
  finalReader.book->mode=picco::Book::Mode::Index;
  finalReader.book->draw(renderer,finalReader.state.as<JsonVariantConst>());
  finalReader.ready=true;
  finalReader.mappedInput.tapX=50;
  finalReader.mappedInput.tapY=680;
  const auto before=finalReader.updates;
  assert(finalReader.handleCustomInput());
  assert(finalReader.updates>before);
}
