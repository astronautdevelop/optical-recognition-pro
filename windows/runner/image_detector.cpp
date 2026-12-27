// windows/runner/image_detector.cpp
#include "image_detector.h"
#include <opencv2/imgproc.hpp>
#include <algorithm>

std::vector<cv::Rect> DetectImageRegions(
    const cv::Mat& image,
    const std::vector<cv::Rect>& text_boxes) {
  if (image.empty()) return {};

  cv::Mat gray;
  cv::cvtColor(image, gray, cv::COLOR_BGR2GRAY);

  // "Ink" = pixel scuri (testo + bordi immagini + foto scure)
  cv::Mat ink;
  cv::threshold(gray, ink, 200, 255, cv::THRESH_BINARY_INV);

  // Rimuove dall'ink le regioni di testo già identificate dall'OCR
  const cv::Rect img_bounds(0, 0, image.cols, image.rows);
  for (const auto& tb : text_boxes) {
    cv::Rect clipped = tb & img_bounds;
    if (clipped.area() > 0) {
      ink(clipped).setTo(0);
    }
  }

  // Dilation per unire pixel sparsi in blocchi compatti
  cv::Mat kernel = cv::getStructuringElement(cv::MORPH_RECT, cv::Size(15, 15));
  cv::Mat dilated;
  cv::dilate(ink, dilated, kernel);

  std::vector<std::vector<cv::Point>> contours;
  cv::findContours(dilated, contours, cv::RETR_EXTERNAL,
                   cv::CHAIN_APPROX_SIMPLE);

  std::vector<cv::Rect> regions;
  for (const auto& c : contours) {
    cv::Rect r = cv::boundingRect(c);
    if (r.width < 40 || r.height < 40) continue;  // troppo piccolo

    // Filtra regioni troppo rade (es. rumore)
    int ink_pixels = cv::countNonZero(ink(r));
    double density = static_cast<double>(ink_pixels) / r.area();
    if (density < 0.03) continue;

    regions.push_back(r);
  }

  std::sort(regions.begin(), regions.end(),
            [](const cv::Rect& a, const cv::Rect& b) { return a.y < b.y; });
  return regions;
}