% List of corrupted images to clean
img_files = {
    'cursed_schematic_01.png', ...
    'cursed_schematic_02.png', ...
    'cursed_schematic_03.png', ...
    'cursed_schematic_04.png', ...
    'cursed_schematic_05.png'
};

% Output names for saving
out_names = {'1', '2', '3', '4', '5'};

% Process each image one by one
for idx = 1:length(img_files)
    fname = img_files{idx};
    outname = out_names{idx};    

    % Read image and convert to gray if needed
    I = imread(fname);
    if size(I, 3) > 1
        gray = rgb2gray(I(:,:,1:3));
    else
        gray = I;
    end
    
    % Median filter to wipe out static noise dots
    I_med = medfilt2(gray, [3 3]);
    
    % 2D FFT to convert pixels into frequencies
    F = fft2(double(I_med));
    Fs = fftshift(F); 
    A = abs(Fs);       
    logA = log(1 + A); 
    
    % Find center of the image
    [rows, cols] = size(I_med);
    x0 = floor(cols / 2) + 1;
    y0 = floor(rows / 2) + 1;
    M = ones(rows, cols);     
    
    % Distance calculation from center
    [x_grid, y_grid] = meshgrid(1:cols, 1:rows);
    d = sqrt((x_grid - x0).^2 + (y_grid - y0).^2); 
    
    % Exclusion circle radius 15 to protect center shapes
    search = d > 15;
    
    % Stats threshold (mean + 4.5 * std dev)
    vals = logA(search);
    mu = mean(vals);
    sigma = std(vals);
    th = mu + 4.5 * sigma; 
    
    % Find coordinates of noise peaks
    [py, px] = find((logA > th) & search);
    
    % Black out noise spikes in mask with radius 4
    for p = 1:length(py)
        dist_to_peak = sqrt((x_grid - px(p)).^2 + (y_grid - py(p)).^2);
        M(dist_to_peak <= 4) = 0;
    end
    
    % Reconstruct using Inverse FFT
    F_filt = Fs .* M;
    F_inv = ifftshift(F_filt);
    restored_c = ifft2(F_inv);
    restored_d = abs(restored_c);
    
    % Scale restored values to 0-255 range
    clean = uint8(255 * (restored_d - min(restored_d(:))) / ...
                     (max(restored_d(:)) - min(restored_d(:))));
    
    % Navy blue and cyan blueprint colors mapping
    t = (0:255)' / 255;
    r_val = (10 * (1 - t) + 120 * t) / 255;
    g_val = (30 * (1 - t) + 220 * t) / 255;
    b_val = (80 * (1 - t) + 255 * t) / 255;
    cmap = [r_val, g_val, b_val];
    
    % Display 5-panel layout window
    fig = figure('Name', ['Restoration: ' outname], 'NumberTitle', 'off', 'Position', [100 100 1300 320]);
    
    subplot(1, 5, 1); imshow(gray); title('1. Original Corrupted');
    subplot(1, 5, 2); imshow(I_med); title('2. Spatial (Median)');
    subplot(1, 5, 3); imshow(logA, []); title('3. Magnitude Spectrum');
    subplot(1, 5, 4); imshow(M); title('4. Frequency Mask');
    ax5 = subplot(1, 5, 5); imshow(clean); title('5. Restored Blueprint');
    colormap(ax5, cmap);
    
    % Save output images to current directory
    saveas(fig, [outname '_5panel.png']);
    imwrite(gray, [outname '_original.png']);
    imwrite(I_med, [outname '_spatial.png']);
    
    spectrum_vis = uint8(255 * (logA - min(logA(:))) / (max(logA(:)) - min(logA(:))));
    imwrite(spectrum_vis, [outname '_spectrum.png']);
    imwrite(uint8(M * 255), [outname '_mask.png']);
    imwrite(clean, [outname '_restored_gray.png']);
    
    blueprint_rgb = ind2rgb(clean, cmap);
    imwrite(blueprint_rgb, [outname '_restored_blueprint.png']);
end
