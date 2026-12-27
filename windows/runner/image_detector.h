// windows/runner/image_detector.h
#ifndef RUNNER_IMAGE_DETECTOR_H_
#define RUNNER_IMAGE_DETECTOR_H_

#include <opencv2/core.hpp>
#include <vector>

// Rileva regioni immagine (non-testo) nella pagina.
// text_boxes: riquadri OCR già noti, da escludere.
// Ritorna i riquadri delle immagini trovate, ordinati per y.
std::vector<cv::Rect> DetectImageRegions(
    const cv::Mat& image,
    const std::vector<cv::Rect>& text_boxes);

#endif  // RUNNER_IMAGE_DETECTOR_H_