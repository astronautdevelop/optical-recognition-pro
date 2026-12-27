#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"

#include "image_detector.h"
#include <opencv2/opencv.hpp>
#include <flutter/standard_method_codec.h>

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());

  image_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(),
      "kiwix_scanner/image_detector",
      &flutter::StandardMethodCodec::GetInstance());
  image_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        HandleImageChannelMethod(call, std::move(result));
      });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}

namespace {
double read_double(const flutter::EncodableMap& m, const char* key,
                   double fallback = 0.0) {
  auto it = m.find(flutter::EncodableValue(key));
  if (it == m.end()) return fallback;
  if (std::holds_alternative<double>(it->second))
    return std::get<double>(it->second);
  if (std::holds_alternative<int32_t>(it->second))
    return static_cast<double>(std::get<int32_t>(it->second));
  if (std::holds_alternative<int64_t>(it->second))
    return static_cast<double>(std::get<int64_t>(it->second));
  return fallback;
}

std::vector<cv::Rect> parse_rects(const flutter::EncodableMap& args,
                                  const char* key) {
  std::vector<cv::Rect> out;
  auto it = args.find(flutter::EncodableValue(key));
  if (it == args.end()) return out;
  const auto* list = std::get_if<flutter::EncodableList>(&it->second);
  if (!list) return out;
  for (const auto& item : *list) {
    const auto* m = std::get_if<flutter::EncodableMap>(&item);
    if (!m) continue;
    out.emplace_back(
        static_cast<int>(read_double(*m, "x")),
        static_cast<int>(read_double(*m, "y")),
        static_cast<int>(read_double(*m, "width")),
        static_cast<int>(read_double(*m, "height")));
  }
  return out;
}
}  // namespace

void FlutterWindow::HandleImageChannelMethod(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  if (call.method_name() != "detectAndCropImages") {
    result->NotImplemented();
    return;
  }
  const auto* args = std::get_if<flutter::EncodableMap>(call.arguments());
  if (!args) {
    result->Error("BAD_ARGS", "Expected map");
    return;
  }

  auto ip_it = args->find(flutter::EncodableValue("imagePath"));
  auto td_it = args->find(flutter::EncodableValue("tempDir"));
  if (ip_it == args->end() || td_it == args->end()) {
    result->Error("BAD_ARGS", "imagePath/tempDir missing");
    return;
  }
  std::string image_path = std::get<std::string>(ip_it->second);
  std::string temp_dir = std::get<std::string>(td_it->second);

  auto text_boxes = parse_rects(*args, "textBoxes");
  auto manual_rects = parse_rects(*args, "manualRects");

  try {
    cv::Mat img = cv::imread(image_path);
    if (img.empty()) {
      result->Error("LOAD_FAIL", "Cannot load: " + image_path);
      return;
    }

    std::vector<cv::Rect> regions;
    if (!manual_rects.empty()) {
      // Selezione manuale: usa direttamente i box forniti
      regions = manual_rects;
    } else {
      // Auto-detection
      regions = DetectImageRegions(img, text_boxes);
    }

    flutter::EncodableList out;
    for (size_t i = 0; i < regions.size(); ++i) {
      const auto& r = regions[i];
      if (r.x < 0 || r.y < 0 || r.x + r.width > img.cols ||
          r.y + r.height > img.rows) {
        continue;
      }
      std::string crop_path =
          temp_dir + "\\img_" + std::to_string(i) + ".png";
      cv::Mat cropped = img(r);
      if (!cv::imwrite(crop_path, cropped)) {
        continue;
      }
      flutter::EncodableMap m;
      m[flutter::EncodableValue("x")] =
          flutter::EncodableValue(static_cast<double>(r.x));
      m[flutter::EncodableValue("y")] =
          flutter::EncodableValue(static_cast<double>(r.y));
      m[flutter::EncodableValue("width")] =
          flutter::EncodableValue(static_cast<double>(r.width));
      m[flutter::EncodableValue("height")] =
          flutter::EncodableValue(static_cast<double>(r.height));
      m[flutter::EncodableValue("cropPath")] =
          flutter::EncodableValue(crop_path);
      out.push_back(flutter::EncodableValue(m));
    }
    result->Success(flutter::EncodableValue(out));
  } catch (const std::exception& e) {
    result->Error("EXCEPTION", e.what());
  } catch (...) {
    result->Error("EXCEPTION", "Unknown error");
  }
}