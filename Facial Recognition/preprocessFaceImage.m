function [faceGray,faceRGB,bbox] = preprocessFaceImage(imgInput,targetSize) % detect and normalize face image

    if nargin < 2 || isempty(targetSize) % use default size when caller does not pass one
        targetSize = [112 92]; % face size
    end

    if ischar(imgInput) || isstring(imgInput) % path image
        img = imread(imgInput); % read the image from disk
    else % otherwise caller already gave raw pixels
        img = imgInput; % use image directly
    end

    if ismatrix(img) % grayscale image needs 3 channels for detector compatibility
        rgb = repmat(img,1,1,3); % copy the single channel into RGB form
    else 
        rgb = img(:,:,1:min(3,size(img,3))); % keep first 3 channels, ignore weird extras
        if size(rgb,3) == 1 % some odd images still end up single channel
            rgb = repmat(rgb,1,1,3); % fix them into RGB shape
        end
    end

    rgb = im2uint8(rgb); % detector likes uint8, so make it standard
    bbox = [1 1 size(rgb,2) size(rgb,1)]; % fallback box is whole image
    cropped = rgb; % fallback crop is the whole image too

    try % face detector can fail on some machines or some images
        detector = vision.CascadeObjectDetector('FrontalFaceCART'); 
         detector.MergeThreshold = 4; % moderate sensitivity, not too loose
        bboxAll = step(detector,rgb); 
        if ~isempty(bboxAll) % if detector found one or more faces
            [~,idx] = max(bboxAll(:,3).*bboxAll(:,4)); % keep biggest face, usually the main one
              
            bbox = localClampBox(bboxAll(idx,:),size(rgb)); % clamp box so it stays inside image
            cropped = imcrop(rgb,bbox); % crop just the detected face area
        end
    catch % if toolbox or detector fails, we just fall back to full image
    end

    if isempty(cropped) || size(cropped,1) < 2 || size(cropped,2) < 2 % guard against broken crops
        cropped = rgb; % reset to full image if crop looks invalid
      bbox = [1 1 size(rgb,2) size(rgb,1)]; % reset box too
    end

    faceRGB = imresize(cropped,targetSize(1:2)); % resize to fixed size, PCA needs consistency
    if size(faceRGB,3) == 1 % make sure output preview is always RGB
        faceRGB = repmat(faceRGB,1,1,3); % expand grayscale back to RGB
    end
    faceGray = im2double(rgb2gray(faceRGB)); % PCA works on grayscale double values
end

function bbox = localClampBox(bbox,imageSize) % keep crop box inside image boundaries
    x = max(1,floor(bbox(1))); % left edge should never go below 1
 y = max(1,floor(bbox(2))); % top edge should never go below 1
    w = max(1,floor(bbox(3))); % width should be at least 1 pixel
 h = max(1,floor(bbox(4))); % height should be at least 1 pixel
    maxW = imageSize(2) - x + 1; % biggest legal width from current x
   maxH = imageSize(1) - y + 1; % biggest legal height from current y
     bbox = [x y min(w,maxW) min(h,maxH)]; % return safe box values
end
