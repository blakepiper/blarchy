"""Serve one open Quickshell radio page. Keep credentials off the command line."""
import json
import os
import sys

from gi.repository import GLib

from radios import Bluetooth, Network


def emit(**event):
  print(json.dumps(event), flush=True)


class Session:
  def __init__(self, page):
    self.pending = None
    self.answer = None
    self.wifi = page == "network"
    self.radio = Network(self.changed) if self.wifi else Bluetooth(self.changed, self.prompt, self.notify)

  def notify(self, message):
    emit(message=message)

  def prompt(self, title, message, entry, answered):
    self.answer = answered
    emit(prompt=dict(title=title, message=message, entry=entry))
    return self.cancel

  def cancel(self):
    self.answer = None
    emit(prompt=None)

  def changed(self):
    if not self.pending:
      self.pending = GLib.timeout_add(200, self.refresh)

  def refresh(self):
    self.pending = None
    try:
      state = self.radio.snapshot()
      for item in state.get("networks", []):
        del item["ssid"]
      emit(state=state)
    except Exception as error:
      self.notify(str(error))
    return False

  def done(self, error=None):
    self.notify(error or "")
    self.changed()

  def request(self, action, key="", value=None):
    if action == "answer":
      answer = self.answer
      self.cancel()
      if answer:
        answer(value)
      return
    if self.wifi:
      if action == "join":
        item = next((n for n in self.radio.snapshot()["networks"] if n["path"] == key), None)
        if not item:
          raise ValueError("Network no longer available.")
        return self.radio.connect_network(item, value, self.done)
      if action in ("activate", "disconnect", "forget"):
        return getattr(self.radio, action)(key, self.done)
      if action == "scan":
        return self.radio.scan(self.done)
      if action == "toggle":
        self.radio.toggle(value)
    elif action == "toggle":
      self.radio.toggle(key, value)
    elif action == "scan":
      self.radio.scan(key)
    elif action == "stop":
      self.radio.stop_scan()
    elif action in ("Pair", "Connect", "Disconnect", "RemoveDevice"):
      device = next(d for d in self.radio.snapshot()["devices"] if d["path"] == key)
      return self.radio.action(device, action, self.done)
    self.done()


def run(page):
  loop = GLib.MainLoop()
  session = Session(page)
  buffer = bytearray()

  def receive(fd, condition):
    data = os.read(fd, 65536)
    if not data:
      loop.quit()
      return False
    buffer.extend(data)
    while b"\n" in buffer:
      line, _, rest = buffer.partition(b"\n")
      buffer[:] = rest
      try:
        session.request(*json.loads(line))
      except Exception as error:
        session.done(str(error))
    return True

  GLib.io_add_watch(0, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, receive)
  session.refresh()
  try:
    loop.run()
  finally:
    if not session.wifi:
      session.radio.close()


if __name__ == "__main__":
  try:
    run(sys.argv[1])
  except Exception as error:
    sys.exit(str(error))
