%% Blue Standard Area Validation
% Created: 12/04/2026
%
% Objective:
% Evaluate the accuracy and repeatability of photograph-based
% estimates of physical area using blue circular standards
% of known diameter.
%
% Dataset:
%   25 GoPro photographs
%   11 blue standards per photograph
%   275 individual standard measurements
%
% One photograph was excluded because it contained an
% incomplete set of blue standards.
%
% Processing workflow:
%   1. Import blue standard measurements
%   2. Calculate equivalent pixel diameters
%   3. Calculate individual linear pixel sizes (cm/pixel)
%   4. Generate stratified calibration and validation subsets
%   5. Estimate physical area of withheld standards
%   6. Compare known and modeled physical areas
%   7. Evaluate accuracy and repeatability

%% Import blue standard measurements

[MeasurementFile, MeasurementPath] = uigetfile( ...
    '*.csv', ...
    'Select the BlueStandardMeasurements CSV file');

assert(~isequal(MeasurementFile, 0), ...
    'No measurement table selected.');

AllCircleResults = readtable( ...
    fullfile(MeasurementPath, MeasurementFile), ...
    'TextType', 'string');

% Display imported measurements
disp(head(AllCircleResults));

% Determine dataset dimensions
n_images = numel(unique(AllCircleResults.GOPROFILE));
n_standards = height(AllCircleResults);

fprintf('Number of photographs: %d\n', n_images);
fprintf('Total standard measurements: %d\n', n_standards);

%% Calculate equivalent pixel diameter

AllCircleResults.EquivalentDiameter_pixels = ...
    sqrt(AllCircleResults.MajorAxis_pixels .* ...
         AllCircleResults.MinorAxis_pixels);

%% Calculate individual linear pixel sizes

% Convert measured diameter from mm to cm
AllCircleResults.Diameter_cm = ...
    AllCircleResults.Diameter_mm ./ 10;

% Calculate linear pixel size (cm/pixel)
AllCircleResults.PixelSize_cmPerPixel = ...
    AllCircleResults.Diameter_cm ./ ...
    AllCircleResults.EquivalentDiameter_pixels;

% Display calculated pixel sizes
disp(AllCircleResults(:, { ...
    'GOPROFILE', ...
    'Location', ...
    'Size', ...
    'Diameter_cm', ...
    'EquivalentDiameter_pixels', ...
    'PixelSize_cmPerPixel'}));

%% Calculate mean pixel size for each photograph

ImageCalibration = groupsummary( ...
    AllCircleResults, ...
    'GOPROFILE', ...
    {'mean', 'std'}, ...
    'PixelSize_cmPerPixel');

disp(ImageCalibration);

%% Calculate image-derived physical area

% Assign photograph-specific mean pixel size to each standard
[~, ImageIdx] = ismember( ...
    AllCircleResults.GOPROFILE, ...
    ImageCalibration.GOPROFILE);

AllCircleResults.MeanPixelSize_cmPerPixel = ...
    ImageCalibration.mean_PixelSize_cmPerPixel(ImageIdx);

% Calculate area conversion factor (cm^2/pixel^2)
AllCircleResults.MeanPixelArea_cm2PerPixel2 = ...
    AllCircleResults.MeanPixelSize_cmPerPixel.^2;

% Calculate modeled physical area (cm^2)
AllCircleResults.ModeledArea_cm2 = ...
    AllCircleResults.RawArea_pixels .* ...
    AllCircleResults.MeanPixelArea_cm2PerPixel2;

%% Generate calibration curve

x = AllCircleResults.RealArea_cm2;
y = AllCircleResults.ModeledArea_cm2;

% Fit linear regression: y = mx + b
mdl = fitlm(x, y);

% Extract regression statistics
slope = mdl.Coefficients.Estimate(2);
intercept = mdl.Coefficients.Estimate(1);
R2 = mdl.Rsquared.Ordinary;

% Generate regression line
x_fit = linspace(0, max(x)*1.05, 100)';
y_fit = predict(mdl, x_fit);

% Create figure
figure('Color', 'w');

scatter(x, y, 35, 'filled', ...
    'MarkerFaceAlpha', 0.5);

hold on;

% Add 1:1 reference line
max_area = max([x; y]) * 1.05;

plot([0 max_area], [0 max_area], ...
    'k--', 'LineWidth', 1.5);

% Add linear regression line
plot(x_fit, y_fit, ...
    'r-', 'LineWidth', 1.5);

% Add regression equation and R-squared
equation_text = sprintf( ...
    'y = %.4fx %+.4f\nR^2 = %.4f', ...
    slope, intercept, R2);

text(0.05, 0.80, equation_text, ...
    'Units', 'normalized', ...
    'FontSize', 12, ...
    'VerticalAlignment', 'top');

% Format figure
xlabel('Real Area (cm^2)');
ylabel('Image-Derived Area (cm^2)');

title('Blue Standard Area Calibration');

xlim([0 max_area]);
ylim([0 max_area]);

axis square;
grid on;
box on;

legend('Blue standards', '1:1 line', ...
    'Linear regression', ...
    'Location', 'northwest');

% Display regression results in Command Window
disp(mdl);