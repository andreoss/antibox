    use super::*;

    #[test]
    fn test_resolution_dpi_formula() {
        assert_eq!(resolution_dpi(1600, 900), 96);
        assert_eq!(resolution_dpi(1280, 720), 96);
        assert_eq!(resolution_dpi(1920, 1080), 96);
        assert_eq!(resolution_dpi(2560, 1440), 96);
        assert_eq!(resolution_dpi(3840, 2160), 134);
    }

    #[test]
    fn test_synthetic_mm() {
        assert!(synthetic_mm(3840, 2160, 1016, 571));
        assert!(synthetic_mm(1920, 1080, 508, 286));
        assert!(!synthetic_mm(3840, 2160, 597, 336));
        assert!(!synthetic_mm(1920, 1080, 294, 165));
        assert!(!synthetic_mm(1920, 1080, 0, 0));
    }

    #[test]
    fn test_detect_falls_back_on_synthetic_mm() {
        assert_eq!(detect(3840, 2160, 0, 0, None), 134);
        assert_eq!(physical_dpi(3840, 2160, 1016, 571), Some(96));
        assert_eq!(physical_dpi(3840, 2160, 597, 336), Some(115));
    }

    #[test]
    fn test_scaled_rounds() {
        set_dpi(96);
        assert_eq!(scaled(19), 19);
        set_dpi(192);
        assert_eq!(scaled(19), 38);
        set_dpi(144);
        assert_eq!(scaled(19), 29);
        set_dpi(96);
    }

