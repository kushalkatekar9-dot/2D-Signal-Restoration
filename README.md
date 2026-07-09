# 2D Image Restoration Pipeline

An automated 2D signal processing pipeline in MATLAB designed to restore corrupted engineering schematics. The script removes scattered salt-and-pepper noise and periodic repeating grid overlays using a combination of spatial filtering and frequency-domain masking.

## Pipeline Overview

The restoration process consists of two primary stages:
1. **Spatial Domain Filtering:** A non-linear median filter is used to clean point-based impulse noise.
2. **Frequency Domain Filtering:** A 2D Fast Fourier Transform (FFT) isolates the periodic grid pattern, which is then blocked using an adaptive notch filter mask before reconstruction.

---

## Technical Breakdown

### 1. Spatial Filtering (Median Filter)
To remove high-frequency salt-and-pepper noise without blurring the sharp boundaries of the schematic drawing, a 2D Median Filter with a $3\times3$ window size is applied.

```matlab
% Apply median filter to remove noise dots
I_med = medfilt2(gray, [3 3]);
```
Original:

<img width="256" height="256" alt="cursed_schematic_01" src="https://github.com/user-attachments/assets/73fc2f00-e211-4b28-be7c-118c962ec416" />

After Spatial Filtering:

<img width="256" height="256" alt="image_3_spatial" src="https://github.com/user-attachments/assets/4ca5096b-7b3f-4f43-b5f6-6e6aa143fce5" />

### 2. Frequency Domain Conversion (2D FFT)
The periodic grid lines repeat at a constant frequency, which translates to symmetric, high-intensity spikes in the frequency domain. The image is transformed using the 2D FFT, shifted to center the low frequencies, and scaled logarithmically for analysis.

```matlab

% Convert to frequency domain
F = fft2(double(I_med));
Fs = fftshift(F); 
A = abs(Fs);       % Magnitude spectrum
logA = log(1 + A); % Log scale for visualization
```
Magnitude Spectrum:

<img width="256" height="256" alt="image_3_spectrum" src="https://github.com/user-attachments/assets/78a60aff-023e-4578-bcdc-41b6cc4379a4" />

### 3. Automated Peak Detection & Notch Masking (Notch Filter)
To block the grid frequencies, a binary mask is generated. The script dynamically calculates a threshold based on the average brightness and standard deviation of the spectrum (excluding a central circle of radius 15 to protect low-frequency drawing details). Any peak exceeding the threshold is blocked using a notch filter circle of radius 4.

```matlab
% Center coordinates
[rows, cols] = size(I_med);
x0 = floor(cols / 2) + 1;
y0 = floor(rows / 2) + 1;
M = ones(rows, cols);

% Distance grid
[x_grid, y_grid] = meshgrid(1:cols, 1:rows);
d = sqrt((x_grid - x0).^2 + (y_grid - y0).^2);

% Protect center region (radius = 15)
R1 = 15;
search = d > R1;

% Threshold calculation
vals = logA(search);
mu = mean(vals);
sigma = std(vals);
th = mu + 4.5 * sigma;

[py, px] = find((logA > th) & search);

% Block noise peaks (radius = 4)
R2 = 4;
for p = 1:length(py)
    dist_to_peak = sqrt((x_grid - px(p)).^2 + (y_grid - py(p)).^2);
    M(dist_to_peak <= R2) = 0;
end
```
Mask:

<img width="256" height="256" alt="image_3_mask" src="https://github.com/user-attachments/assets/fb3bee2a-f2a5-4337-8c58-995f75d7e78e" />

### 4. Reconstruction & Blueprint Styling
The frequency spectrum is multiplied by the notch mask to remove the grid interference. The Inverse 2D FFT is applied, the output is normalized, and a custom colormap is applied to style the output as a classic blueprint.

```matlab
% Apply mask and Inverse FFT
F_filt = Fs .* M;
F_inv = ifftshift(F_filt);
restored_c = ifft2(F_inv);
restored_d = abs(restored_c);

% Normalize pixels to 0-255
clean = uint8(255 * (restored_d - min(restored_d(:))) / ...
                 (max(restored_d(:)) - min(restored_d(:))));

% Create blueprint color mapping
t = (0:255)' / 255;
r_val = (10 * (1 - t) + 120 * t) / 255;
g_val = (30 * (1 - t) + 220 * t) / 255;
b_val = (80 * (1 - t) + 255 * t) / 255;
cmap = [r_val, g_val, b_val];
```
Restored:

<img width="256" height="256" alt="image_3_restored_gray" src="https://github.com/user-attachments/assets/ea7d901f-56a4-4c80-9f53-cb13b8a3824b" />

Blueprint:

<img width="256" height="256" alt="image_3_restored_blueprint" src="https://github.com/user-attachments/assets/a42b24b6-c97a-4f09-9bc6-4e048aa89c68" />

---

## Results

Below are the step-by-step restoration pipeline outputs for all five target schematics:

### 1.
<img width="1977" height="410" alt="image_1_5panel" src="https://github.com/user-attachments/assets/c3dcad64-6245-464a-ae23-43bfd493f264" />

### 2.
<img width="1977" height="410" alt="image_2_5panel" src="https://github.com/user-attachments/assets/0baafeea-abcb-4390-9bd0-d14c1ec4b233" />

### 3.
<img width="1977" height="410" alt="image_3_5panel" src="https://github.com/user-attachments/assets/48edbab7-c9d8-4e7a-a2b0-3b25479ec576" />

### 4.
<img width="1977" height="410" alt="image_4_5panel" src="https://github.com/user-attachments/assets/7dde1e58-19ce-478f-8bef-d3481fbcc9e1" />

### 5.
<img width="1977" height="410" alt="image_5_5panel" src="https://github.com/user-attachments/assets/42d4971e-7f60-46be-a5d1-4f9f326ee938" />


---

## Usage

1. Place your corrupted PNG files in the working directory and list their names in the list in code
   ```matlab
   run('restore_images.m')
   ```
2. The original, intermediate, and final blueprint images will be saved directly in the working directory in a folder named results.
