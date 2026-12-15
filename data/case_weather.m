function w = case_weather()
% Weather of the study day 2026-10-26 for the three supplier zones, used by make_caseS / make_caseL.
% Raw hourly data come from the Open-Meteo historical API (one grid point per zone) and are stored
% in data/weather_raw_<zone>.csv; if such a file exists it is read instead of downloading again.
%   JH: Johor (1.90767 N, 103.69079 E)  PM: central Peninsular Malaysia (3.1 N, 102.3 E)
%   VN: southern Vietnam offshore (9.5 N, 108 E)
% Output (SGT, UTC+8): w.hour [24 x 1] hour start; w.GHI_JH, w.GHI_PM [24 x 1] hourly mean GHI (W/m2);
%   w.wind_VN_start, w.wind_VN_end [24 x 1] 100 m wind speed at the start and end of the hour (m/s);
%   w.solar_JH, w.solar_PM, w.wind_VN [1 x 48] half-hourly availability (pu); w.url{z} request URLs
% Conversion:
%   PV pu = min(1, GHI/1000 * 0.85 * 1.2) per hour (GHI in W/m2), split into two half hours m -/+ (m_next - m_prev)/8, clipped to [0, 1] with the hourly mean conserved;
%   wind pu: cubic power curve (cut-in 3, rated 12, cut-out 25 m/s) at the full hours, hourly mean of
%   the two end points, then the same mean-conserving half-hour split.
folder = fileparts(mfilename('fullpath'));
zones = ["JH", "PM", "VN"];
lat = [1.90767, 3.1, 9.5];
lon = [103.69079, 102.3, 108];
for z = 1:3
    w.url{z} = sprintf(['https://archive-api.open-meteo.com/v1/archive?latitude=%g&longitude=%g' ...
        '&start_date=2026-10-26&end_date=2026-10-27&hourly=shortwave_radiation,wind_speed_100m' ...
        '&wind_speed_unit=ms&timezone=Asia%%2FSingapore'], lat(z), lon(z));
    file = fullfile(folder, "weather_raw_" + zones(z) + ".csv");
    if ~isfile(file)
        j = webread(w.url{z});
        raw = table(string(j.hourly.time), j.hourly.shortwave_radiation, j.hourly.wind_speed_100m, ...
            'VariableNames', {'time_SGT', 'shortwave_radiation_W_m2', 'wind_speed_100m_ms'});
        raw.grid_lat = repmat(j.latitude, height(raw), 1);
        raw.grid_lon = repmat(j.longitude, height(raw), 1);
        writetable(raw, file);
    end
    raw = readtable(file, 'TextType', 'string');
    % Open-Meteo radiation at time stamp h+1 is the mean over the preceding hour [h, h+1)
    ghi = raw.shortwave_radiation_W_m2(2:25);
    wind = raw.wind_speed_100m_ms(1:25);              % instantaneous, at 00:00 ... 24:00
    if zones(z) == "JH", w.GHI_JH = ghi; w.solar_JH = solar_halfhour(ghi); end
    if zones(z) == "PM", w.GHI_PM = ghi; w.solar_PM = solar_halfhour(ghi); end
    if zones(z) == "VN"
        w.wind_VN_start = wind(1:24); w.wind_VN_end = wind(2:25);
        w.wind_VN = wind_halfhour(wind);
    end
    w.grid(z, :) = [raw.grid_lat(1), raw.grid_lon(1)];
end
w.hour = (0:23)';
w.zones = zones;
end

function pu = solar_halfhour(ghi)
% Hourly PV availability split into half hours with the hourly mean conserved
m = min(1, ghi(:)' / 1000 * 0.85 * 1.2);
mp = [0, m(1:end-1)]; mn = [m(2:end), 0];
pu = zeros(1, 48);
for h = 1:24
    s = (mn(h) - mp(h)) / 8;
    first = m(h) - s; second = m(h) + s;
    if first < 0, first = 0; second = 2 * m(h); end
    if second < 0, second = 0; first = 2 * m(h); end
    if first > 1, first = 1; second = 2 * m(h) - 1; end
    if second > 1, second = 1; first = 2 * m(h) - 1; end
    pu(2*h - 1) = first; pu(2*h) = second;
end
end

function pu = wind_halfhour(v_hour)
% Half-hourly wind availability from instantaneous hourly speeds v_hour [25 x 1] (00:00 ... 24:00):
% power curve at the full hours, hourly mean of the two end points, then the same mean-conserving
% half-hour split as for PV (the first and last hour use their own value as the missing neighbour)
c = zeros(1, 25);
for k = 1:25
    if v_hour(k) >= 12 && v_hour(k) < 25
        c(k) = 1;
    elseif v_hour(k) >= 3 && v_hour(k) < 12
        c(k) = (v_hour(k)^3 - 3^3) / (12^3 - 3^3);
    end
end
m = (c(1:24) + c(2:25)) / 2;
mp = [m(1), m(1:end-1)]; mn = [m(2:end), m(end)];
pu = zeros(1, 48);
for h = 1:24
    s = (mn(h) - mp(h)) / 8;
    first = min(max(m(h) - s, 0), 1); second = 2 * m(h) - first;
    pu(2*h - 1) = first; pu(2*h) = second;
end
end
